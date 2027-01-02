-- Existing expense records and accounting workflows are preserved.
alter table public.hoho_project_expenses
 add column trade_code text,
 add column trade_name text,
 add column order_id uuid references public.hoho_project_orders(id),
 add column estimate_item_code text,
 add column estimate_item_name text,
 add column catalog_revision integer;
create index hoho_expenses_order_link on public.hoho_project_expenses(order_id) where order_id is not null;
create function public.hoho_expense_context(project_key text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare vendors jsonb; orders jsonb; rev integer;
begin
 if auth.uid() is null or not public.hoho_access() or not (
   public.hoho_site_access(project_key) or exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.active and s.staff_role in ('최고관리자','부관리자'))
 ) then raise insufficient_privilege; end if;
 if not exists(select 1 from public.hoho_records p where p.category='receptions' and p.parent_id='' and p.record_id=project_key and p.payload->>'status' in ('contract','construct','done') and coalesce(p.payload->>'isVendor','false')<>'true' and coalesce(p.payload->>'isDeleted','false')<>'true') then raise exception 'invalid project'; end if;
 select revision into rev from public.hoho_trade_catalog where id=1;
 select coalesce(jsonb_agg(jsonb_build_object('id',r.record_id,'name',r.payload->>'vendorName','categories',public.hoho_vendor_categories(r.payload)) order by r.payload->>'vendorName',r.record_id),'[]'::jsonb) into vendors
 from public.hoho_records r where r.category='receptions' and r.parent_id='' and r.payload->>'isVendor'='true' and r.payload->>'status'='승인' and coalesce(r.payload->>'isDeleted','false')<>'true' and btrim(coalesce(r.payload->>'vendorName',''))<>'' and jsonb_array_length(public.hoho_vendor_categories(r.payload))>0;
 select coalesce(jsonb_agg(jsonb_build_object('id',o.id,'vendorId',o.vendor_id,'vendorName',o.vendor_name,'vendorCategory',o.vendor_category,'tradeCode',o.trade_code,'tradeName',o.trade_name,'itemName',coalesce(o.estimate_item_name,o.material->>'품목',o.category),'room',o.room_name,'part',o.part_name,'quantity',o.quantity,'unit',o.unit,'expenseCount',(select count(*) from public.hoho_project_expenses e where e.order_id=o.id and e.deleted_at is null)) order by o.created_at desc,o.id),'[]'::jsonb) into orders
 from public.hoho_project_orders o where o.project_id=project_key and btrim(coalesce(o.vendor_category,''))<>''
 and exists(select 1 from jsonb_array_elements(vendors) v where v->>'id'=o.vendor_id);
 return jsonb_build_object('vendors',vendors,'orders',orders,'catalogRevision',rev);
end $$;
create function public.hoho_expense_read_linked(project_key text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare result jsonb;
begin
 if auth.uid() is null or not public.hoho_access() or not (
   public.hoho_site_access(project_key) or exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.active and s.staff_role in ('최고관리자','부관리자'))
 ) then raise insufficient_privilege; end if;
 select coalesce(jsonb_agg(to_jsonb(v)||jsonb_build_object('trade_code',e.trade_code,'trade_name',e.trade_name,'order_id',e.order_id,'estimate_item_code',e.estimate_item_code,'estimate_item_name',e.estimate_item_name,'catalog_revision',e.catalog_revision) order by v.expense_date desc nulls first,v.registered_at desc,v.id),'[]'::jsonb)
 into result from public.hoho_expense_read(project_key) v join public.hoho_project_expenses e on e.id=v.id;
 return result;
end $$;
create function public.hoho_expense_save_linked_batch(project_key text,entries jsonb,dates jsonb,expected_catalog_revision integer)
returns void language plpgsql security definer set search_path='' as $$
declare a jsonb; v jsonb; g jsonb; c public.hoho_trade_catalog%rowtype;
 o public.hoho_project_orders%rowtype; old public.hoho_project_expenses%rowtype;
 chosen text; vendor text; order_key uuid; tc text; tn text; ic text; it text; eid uuid; amount bigint; day date;
begin
 if auth.uid() is null or not public.hoho_access() or not (
   public.hoho_site_access(project_key) or exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.active and s.staff_role in ('최고관리자','부관리자'))
 ) then raise insufficient_privilege; end if;
 if not exists(select 1 from public.hoho_records p where p.category='receptions' and p.parent_id='' and p.record_id=project_key and p.payload->>'status' in ('contract','construct','done') and coalesce(p.payload->>'isVendor','false')<>'true' and coalesce(p.payload->>'isDeleted','false')<>'true') then raise exception 'invalid project'; end if;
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
   if not found or btrim(coalesce(v->>'vendorName',''))='' then raise exception 'invalid vendor'; end if;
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
end $$;
revoke all on function public.hoho_expense_context(text),public.hoho_expense_read_linked(text),public.hoho_expense_save_linked_batch(text,jsonb,jsonb,integer) from public,anon,authenticated;
grant execute on function public.hoho_expense_context(text),public.hoho_expense_read_linked(text),public.hoho_expense_save_linked_batch(text,jsonb,jsonb,integer) to authenticated;
notify pgrst,'reload schema';
