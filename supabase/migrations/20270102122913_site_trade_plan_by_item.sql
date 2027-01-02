-- New read endpoint retains legacy RPC and historical photo/memo keys.
create function public.hoho_site_trade_plan(project_key text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare p jsonb; e jsonb; est_id text; source text:='none'; lines jsonb:='[]'::jsonb;
 c public.hoho_trade_catalog%rowtype; result jsonb; directory jsonb;
begin
 if auth.uid() is null or not public.hoho_site_access(project_key) then raise insufficient_privilege; end if;
 select payload into p from public.hoho_records
 where category='receptions' and parent_id='' and record_id=project_key
 and coalesce(payload->>'isDeleted','false')<>'true' and coalesce(payload->>'isVendor','false')<>'true';
 est_id:=btrim(coalesce(p->>'contractEstimate',''));
 if est_id<>'' then
   if p->'contractEstimateSnapshot'->>'estimateId'=est_id and jsonb_typeof(p->'contractEstimateSnapshot'->'estimate'->'estimateLines')='array' then
     e:=p->'contractEstimateSnapshot'->'estimate'; source:='snapshot';
   else
     select payload into e from public.hoho_records where category='estimates' and parent_id='' and record_id=est_id
     and payload->>'receptionId'=project_key and coalesce(payload->>'isDeleted','false')<>'true'
     and coalesce(payload->>'isTestEstimate','false')<>'true';
     if jsonb_typeof(e->'estimateLines')='array' then source:='linked'; end if;
   end if;
 end if;
 if jsonb_typeof(e->'estimateLines')='array' then lines:=e->'estimateLines'; end if;
 select * into c from public.hoho_trade_catalog where id=1;
 select coalesce(jsonb_agg(jsonb_build_object('code',g->>'code','name',g->>'name','active',g->'active') order by ord),'[]'::jsonb)
 into directory from jsonb_array_elements(coalesce(c.groups,'[]'::jsonb)) with ordinality d(g,ord);
 with eligible as (
   select l.v as item,l.ord,c.item_rules->(l.v->>'code') as rule
   from jsonb_array_elements(lines) with ordinality l(v,ord)
   where jsonb_typeof(l.v)='object' and coalesce(l.v->>'isExcluded','false')<>'true'
     and char_length(btrim(coalesce(l.v->>'group',''))) between 1 and 80 and btrim(l.v->>'group')<>'전체'
     and case when coalesce(l.v->>'quantity','') ~ '^[0-9]+([.][0-9]+)?$' then (l.v->>'quantity')::numeric>0 else false end
 ), mapped as (
   select x.item,x.ord,g.value as master,
     coalesce('trade:'||(g.value->>'code'),btrim(x.item->>'group')) as trade_key
   from eligible x left join lateral (
     select value from jsonb_array_elements(coalesce(c.groups,'[]'::jsonb)) with ordinality d(value,ord)
     where case when x.rule ? 'tradeCode' then value->>'code'=x.rule->>'tradeCode'
       else value->>'name'=x.item->>'group' or (value->'aliases') ? (x.item->>'group') end
     order by ord limit 1
   ) g on true
 ), grouped as (
   select trade_key,master->>'code' as trade_code,count(*) as items,min(ord) as first_position,
     jsonb_agg(jsonb_build_object('code',item->>'code','group',item->>'group','name',item->>'name','space',item->>'space','room',item->>'room') order by ord) as estimate_items
   from mapped group by trade_key,master->>'code'
 )
 select coalesce(jsonb_agg(jsonb_build_object('trade',trade_key,'trade_code',trade_code,'items',items,'estimate_items',estimate_items) order by first_position),'[]'::jsonb)
 into result from grouped;
 return jsonb_build_object('source',source,'catalog_revision',c.revision,'trade_catalog',directory,'trades',result);
end $$;
revoke all on function public.hoho_site_trade_plan(text) from public,anon,authenticated;
grant execute on function public.hoho_site_trade_plan(text) to authenticated;
notify pgrst,'reload schema';
