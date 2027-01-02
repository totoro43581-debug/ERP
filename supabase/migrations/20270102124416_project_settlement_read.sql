-- One consistent read-only view of contract, receipts, and recorded costs.
create function public.hoho_project_settlement_read(project_key text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare p jsonb; e jsonb; est_id text; source text:='none'; payments jsonb; lines jsonb; costs jsonb; catalog jsonb; totals jsonb;
begin
 if auth.uid() is null or not public.hoho_access() or not (
   public.hoho_site_access(project_key) or exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.active and s.staff_role in ('최고관리자','부관리자'))
 ) then raise insufficient_privilege; end if;
 select payload into p from public.hoho_records where category='receptions' and parent_id='' and record_id=project_key
 and payload->>'status' in ('contract','construct','done') and coalesce(payload->>'isVendor','false')<>'true' and coalesce(payload->>'isDeleted','false')<>'true';
 if not found then raise exception 'invalid project'; end if;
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
 into costs from (select trade_code,trade_name,category,sum(supply) supply from public.hoho_project_expenses where project_id=project_key and deleted_at is null group by trade_code,trade_name,category) g;
 select jsonb_build_object(
   'count',count(*),'supply',coalesce(sum(supply),0),
   'total',coalesce(sum(supply+(supply+5)/10),0),
   'paidTotal',coalesce(sum(supply+(supply+5)/10) filter(where paid and expense_date is not null),0),
   'unpaidTotal',coalesce(sum(supply+(supply+5)/10) filter(where not paid and expense_date is not null),0),
   'undatedTotal',coalesce(sum(supply+(supply+5)/10) filter(where expense_date is null),0),
   'undatedCount',count(*) filter(where expense_date is null),
   'invalidPaidCount',count(*) filter(where paid and expense_date is null),
   'unclassifiedCount',count(*) filter(where trade_code is null)
 ) into totals from public.hoho_project_expenses where project_id=project_key and deleted_at is null;
 return jsonb_build_object('status',p->>'status','contractSupply',p->'payTotalSupply','contractVat',p->'payTotalVat','contractTotal',p->'payTotalSum','payments',payments,'estimateSource',source,'estimateId',case when source<>'none' then est_id else null end,'estimateLines',lines,'tradeCatalog',catalog,'costGroups',costs,'expenses',totals);
end $$;
revoke all on function public.hoho_project_settlement_read(text) from public,anon,authenticated;
grant execute on function public.hoho_project_settlement_read(text) to authenticated;
notify pgrst,'reload schema';
