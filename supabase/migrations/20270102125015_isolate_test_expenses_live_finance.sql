-- Preserve existing records; isolate explicitly identified dummy finance.
create function public.hoho_finance_test_record(record_key text,payload jsonb)
returns boolean language sql immutable set search_path='' as $$
 select upper(coalesce(record_key,'')) like 'TEST-%'
 or lower(coalesce(payload->>'isTest','false'))='true'
 or upper(ltrim(coalesce(payload->>'vendorName',''))) like '[TEST]%'
 or upper(ltrim(coalesce(payload->>'projectName',''))) like '[TEST]%'
 or upper(ltrim(coalesce(payload->>'project',''))) like '[TEST]%'
$$;
alter table public.hoho_project_expenses add column is_test boolean not null default false;
update public.hoho_project_expenses e set is_test=true where
 upper(e.vendor_id) like 'TEST-%' or upper(e.project_id) like 'TEST-%'
 or upper(ltrim(e.vendor_name)) like '[TEST]%' or upper(ltrim(e.memo)) like '[TEST]%'
 or exists(select 1 from public.hoho_records r where r.category='receptions' and r.parent_id='' and r.record_id in(e.vendor_id,e.project_id) and public.hoho_finance_test_record(r.record_id,r.payload));
-- Old clients also preserve classification. Test flags are not automatically cleared.
create function public.hoho_expense_mark_test()
returns trigger language plpgsql set search_path='' as $$
begin
 new.is_test:=new.is_test or upper(new.vendor_id) like 'TEST-%' or upper(new.project_id) like 'TEST-%'
 or upper(ltrim(new.vendor_name)) like '[TEST]%' or upper(ltrim(new.memo)) like '[TEST]%'
 or exists(select 1 from public.hoho_records r where r.category='receptions' and r.parent_id='' and r.record_id in(new.vendor_id,new.project_id) and public.hoho_finance_test_record(r.record_id,r.payload));
 return new;
end $$;
revoke all on function public.hoho_expense_mark_test() from public,anon,authenticated;
create trigger hoho_expense_mark_test before insert or update of vendor_id,project_id,vendor_name,memo on public.hoho_project_expenses for each row execute function public.hoho_expense_mark_test();
CREATE OR REPLACE FUNCTION public.hoho_expense_read(project_key text DEFAULT NULL::text)
 RETURNS TABLE(id uuid, project_id text, project_name text, contract_no text, category text, vendor_name text, supply bigint, memo text, expense_date date, accounting_color text, can_delete boolean, paid boolean, reported boolean, planned_date date, registered_at timestamp with time zone, accounting_note text, accounting_revision integer)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if not public.hoho_access() then raise insufficient_privilege; end if;
 if project_key is null and not exists(select 1 from public.hoho_staff where hoho_staff.id=auth.uid() and staff_role in ('최고관리자','부관리자')) then raise insufficient_privilege; end if;
 return query select e.id,e.project_id,coalesce(p.payload->>'project',p.payload->>'projectName',''),coalesce(p.payload->>'contractNo',''),e.category,e.vendor_name,e.supply,e.memo,e.expense_date,e.accounting_color,(not e.paid and not e.reported and (exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.staff_role='최고관리자') or (e.created_by=auth.uid() and e.accounting_color is null and not e.paid and not e.reported and e.planned_date is null))),e.paid,e.reported,e.planned_date,e.created_at,e.accounting_note,e.accounting_revision
 from public.hoho_project_expenses e join public.hoho_records p on p.category='receptions' and p.parent_id='' and p.record_id=e.project_id
 where e.deleted_at is null and not e.is_test and not public.hoho_finance_test_record(p.record_id,p.payload) and ((project_key is null and e.expense_date is not null) or e.project_id=project_key) and coalesce(p.payload->>'isDeleted','false')<>'true'
 order by e.expense_date desc nulls first,e.created_at desc,e.id;
end $function$
;

CREATE OR REPLACE FUNCTION public.hoho_expense_context(project_key text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare vendors jsonb; orders jsonb; rev integer; test_project boolean;
begin
 if auth.uid() is null or not public.hoho_access() or not (
   public.hoho_site_access(project_key) or exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.active and s.staff_role in ('최고관리자','부관리자'))
 ) then raise insufficient_privilege; end if;
 if not exists(select 1 from public.hoho_records p where p.category='receptions' and p.parent_id='' and p.record_id=project_key and p.payload->>'status' in ('contract','construct','done') and coalesce(p.payload->>'isVendor','false')<>'true' and coalesce(p.payload->>'isDeleted','false')<>'true') then raise exception 'invalid project'; end if;
 select revision into rev from public.hoho_trade_catalog where id=1;
 select public.hoho_finance_test_record(record_id,payload) into test_project from public.hoho_records where category='receptions' and parent_id='' and record_id=project_key;
 select coalesce(jsonb_agg(jsonb_build_object('id',r.record_id,'name',r.payload->>'vendorName','categories',public.hoho_vendor_categories(r.payload)) order by r.payload->>'vendorName',r.record_id),'[]'::jsonb) into vendors
 from public.hoho_records r where r.category='receptions' and r.parent_id='' and r.payload->>'isVendor'='true' and r.payload->>'status'='승인' and coalesce(r.payload->>'isDeleted','false')<>'true' and btrim(coalesce(r.payload->>'vendorName',''))<>'' and jsonb_array_length(public.hoho_vendor_categories(r.payload))>0 and not public.hoho_finance_test_record(r.record_id,r.payload) and not test_project;
 select coalesce(jsonb_agg(jsonb_build_object('id',o.id,'vendorId',o.vendor_id,'vendorName',o.vendor_name,'vendorCategory',o.vendor_category,'tradeCode',o.trade_code,'tradeName',o.trade_name,'itemName',coalesce(o.estimate_item_name,o.material->>'품목',o.category),'room',o.room_name,'part',o.part_name,'quantity',o.quantity,'unit',o.unit,'expenseCount',(select count(*) from public.hoho_project_expenses e where e.order_id=o.id and e.deleted_at is null and not e.is_test)) order by o.created_at desc,o.id),'[]'::jsonb) into orders
 from public.hoho_project_orders o where o.project_id=project_key and btrim(coalesce(o.vendor_category,''))<>''
 and exists(select 1 from jsonb_array_elements(vendors) v where v->>'id'=o.vendor_id);
 return jsonb_build_object('vendors',vendors,'orders',orders,'catalogRevision',rev,'isTestProject',test_project);
end $function$
;

CREATE OR REPLACE FUNCTION public.hoho_expense_save_linked_batch(project_key text, entries jsonb, dates jsonb, expected_catalog_revision integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare a jsonb; v jsonb; g jsonb; c public.hoho_trade_catalog%rowtype;
 o public.hoho_project_orders%rowtype; old public.hoho_project_expenses%rowtype;
 chosen text; vendor text; order_key uuid; tc text; tn text; ic text; it text; eid uuid; amount bigint; day date;
begin
 if auth.uid() is null or not public.hoho_access() or not (
   public.hoho_site_access(project_key) or exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.active and s.staff_role in ('최고관리자','부관리자'))
 ) then raise insufficient_privilege; end if;
 if not exists(select 1 from public.hoho_records p where p.category='receptions' and p.parent_id='' and p.record_id=project_key and p.payload->>'status' in ('contract','construct','done') and coalesce(p.payload->>'isVendor','false')<>'true' and coalesce(p.payload->>'isDeleted','false')<>'true') then raise exception 'invalid project'; end if;
 if exists(select 1 from public.hoho_records where category='receptions' and parent_id='' and record_id=project_key and public.hoho_finance_test_record(record_id,payload)) then raise exception 'test project excluded from live finance'; end if;
 if jsonb_typeof(entries) is distinct from 'array' or jsonb_typeof(dates) is distinct from 'array' then raise exception 'invalid batch'; end if;
 if jsonb_array_length(entries)+jsonb_array_length(dates) not between 1 and 500 then raise exception 'invalid batch size'; end if;
 if jsonb_array_length(entries)>0 then
   select * into c from public.hoho_trade_catalog where id=1 for share;
   if not found or expected_catalog_revision is distinct from c.revision then raise exception 'catalog revision conflict'; end if;
 end if;
 for a in select value from jsonb_array_elements(entries) order by value->>'id' loop
   eid:=(a->>'id')::uuid; amount:=(a->>'supply')::bigint; day:=(a->>'date')::date;
   vendor:=a->>'vendorId'; chosen:=btrim(coalesce(a->>'category','')); order_key:=nullif(a->>'orderId','')::uuid;
   if eid is null or amount is null or amount<=0 or amount>900000000000000 or chosen='' or char_length(chosen)>200 or char_length(coalesce(a->>'memo',''))>3000 then raise exception 'invalid expense'; end if;
   select * into old from public.hoho_project_expenses where id=eid for update;
   if found then
     if old.deleted_at is not null or old.project_id<>project_key or old.created_by<>auth.uid() or old.vendor_id is distinct from vendor or old.category is distinct from chosen or old.order_id is distinct from order_key or old.supply<>amount or old.memo<>coalesce(a->>'memo','') or old.expense_date is distinct from day then raise exception 'expense conflict'; end if;
     continue;
   end if;
   select payload into v from public.hoho_records where category='receptions' and parent_id='' and record_id=vendor and payload->>'isVendor'='true' and payload->>'status'='승인' and coalesce(payload->>'isDeleted','false')<>'true' for share;
   if not found or btrim(coalesce(v->>'vendorName',''))='' or public.hoho_finance_test_record(vendor,v) then raise exception 'invalid vendor'; end if;
   if upper(ltrim(coalesce(a->>'memo',''))) like '[TEST]%' then raise exception 'test expense excluded from live finance'; end if;
   tc:=null; tn:=null; ic:=null; it:=null;
   if order_key is not null then
     select * into o from public.hoho_project_orders where id=order_key and project_id=project_key for share;
     if not found or o.vendor_id is distinct from vendor or o.vendor_category is distinct from chosen then raise exception 'invalid order link'; end if;
     tc:=o.trade_code; tn:=o.trade_name; ic:=o.estimate_item_code; it:=o.estimate_item_name;
   else
     if not (public.hoho_vendor_categories(v) ? chosen) then raise exception 'invalid vendor category'; end if;
   end if;
   if tc is null then
     select value into g from jsonb_array_elements(c.groups) where value->>'active'='true' and (value->'aliases') ? chosen limit 1;
     tc:=g->>'code'; tn:=g->>'name';
   end if;
   insert into public.hoho_project_expenses(id,project_id,vendor_id,category,vendor_name,supply,memo,expense_date,trade_code,trade_name,order_id,estimate_item_code,estimate_item_name,catalog_revision)
   values(eid,project_key,vendor,chosen,v->>'vendorName',amount,coalesce(a->>'memo',''),day,tc,tn,order_key,ic,it,c.revision)
   on conflict(id) do nothing;
   select * into strict old from public.hoho_project_expenses where id=eid;
   if old.deleted_at is not null or old.project_id<>project_key or old.created_by<>auth.uid() or old.vendor_id is distinct from vendor or old.category is distinct from chosen or old.order_id is distinct from order_key or old.supply<>amount or old.memo<>coalesce(a->>'memo','') or old.expense_date is distinct from day then raise exception 'expense conflict'; end if;
 end loop;
 for a in select value from jsonb_array_elements(dates) order by value->>'id' loop
   perform public.hoho_expense_confirm_date(project_key,(a->>'id')::uuid,(a->>'date')::date);
 end loop;
end $function$
;

CREATE OR REPLACE FUNCTION public.hoho_project_settlement_read(project_key text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p jsonb; e jsonb; est_id text; source text:='none'; payments jsonb; lines jsonb; costs jsonb; catalog jsonb; totals jsonb;
begin
 if auth.uid() is null or not public.hoho_access() or not (
   public.hoho_site_access(project_key) or exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.active and s.staff_role in ('최고관리자','부관리자'))
 ) then raise insufficient_privilege; end if;
 select payload into p from public.hoho_records where category='receptions' and parent_id='' and record_id=project_key
 and payload->>'status' in ('contract','construct','done') and coalesce(payload->>'isVendor','false')<>'true' and coalesce(payload->>'isDeleted','false')<>'true';
 if not found then raise exception 'invalid project'; end if;
 if public.hoho_finance_test_record(project_key,p) then return jsonb_build_object('isTestProject',true); end if;
 est_id:=btrim(coalesce(p->>'contractEstimate',''));
 if est_id<>'' then
   if p->'contractEstimateSnapshot'->>'estimateId'=est_id and jsonb_typeof(p->'contractEstimateSnapshot'->'estimate'->'estimateLines')='array' then
     e:=p->'contractEstimateSnapshot'->'estimate'; source:='snapshot';
   else
     select payload into e from public.hoho_records where category='estimates' and parent_id='' and record_id=est_id
      and payload->>'receptionId'=project_key and coalesce(payload->>'isDeleted','false')<>'true' and coalesce(payload->>'isTestEstimate','false')<>'true';
     if jsonb_typeof(e->'estimateLines')='array' then source:='linked'; end if;
   end if;
 end if;
 select jsonb_agg(jsonb_build_object('stage',stage,'supply',p->('pay'||stage||'Supply'),'vat',p->('pay'||stage||'Vat'),'total',p->('pay'||stage||'Sum'),'checked',p->('pay'||stage||'Checked'),'date',p->('pay'||stage||'Date')) order by ord)
 into payments from unnest(array['Deposit','Start','Mid1','Mid2','Final']) with ordinality s(stage,ord);
 -- Preserve effective stored line amounts including quantity reductions on revised estimates.
 select coalesce(jsonb_agg(jsonb_build_object('code',v->>'code','group',v->>'group','amount',v->'amount') order by ord),'[]'::jsonb) into lines
 from jsonb_array_elements(case when source<>'none' then e->'estimateLines' else '[]'::jsonb end) with ordinality l(v,ord)
 where jsonb_typeof(v)='object';
 select jsonb_build_object('revision',revision,'groups',groups,'item_rules',item_rules) into catalog from public.hoho_trade_catalog where id=1;
 select coalesce(jsonb_agg(jsonb_build_object('trade_code',g.trade_code,'trade_name',g.trade_name,'category',g.category,'supply',g.supply) order by g.trade_code,g.category,g.trade_name),'[]'::jsonb)
 into costs from (select trade_code,trade_name,category,sum(supply) supply from public.hoho_project_expenses where project_id=project_key and deleted_at is null and not is_test group by trade_code,trade_name,category) g;
 select jsonb_build_object(
   'count',count(*),'supply',coalesce(sum(supply),0),
   'total',coalesce(sum(supply+(supply+5)/10),0),
   'paidTotal',coalesce(sum(supply+(supply+5)/10) filter(where paid and expense_date is not null),0),
   'unpaidTotal',coalesce(sum(supply+(supply+5)/10) filter(where not paid and expense_date is not null),0),
   'undatedTotal',coalesce(sum(supply+(supply+5)/10) filter(where expense_date is null),0),
   'undatedCount',count(*) filter(where expense_date is null),
   'invalidPaidCount',count(*) filter(where paid and expense_date is null),
   'unclassifiedCount',count(*) filter(where trade_code is null)
 ) into totals from public.hoho_project_expenses where project_id=project_key and deleted_at is null and not is_test;
 return jsonb_build_object('isTestProject',false,'excludedTestCount',(select count(*) from public.hoho_project_expenses where project_id=project_key and deleted_at is null and is_test),'status',p->>'status','contractSupply',p->'payTotalSupply','contractVat',p->'payTotalVat','contractTotal',p->'payTotalSum','payments',payments,'estimateSource',source,'estimateId',case when source<>'none' then est_id else null end,'estimateLines',lines,'tradeCatalog',catalog,'costGroups',costs,'expenses',totals);
end $function$
;

notify pgrst,'reload schema';
