create table public.hoho_site_memos (
 id uuid primary key default gen_random_uuid(),
 project_id text not null,
 trade text not null check(char_length(btrim(trade)) between 1 and 80 and trade<>'전체'),
 memo text not null check(char_length(btrim(memo)) between 1 and 3000),
 created_by uuid not null default auth.uid(),
 created_at timestamptz not null default now()
);
alter table public.hoho_site_memos enable row level security;
revoke all on public.hoho_site_memos from public,anon,authenticated;
grant select,insert on public.hoho_site_memos to authenticated;
create policy site_memo_read on public.hoho_site_memos for select to authenticated
 using (auth.uid() is not null and public.hoho_site_access(project_id));
create policy site_memo_insert on public.hoho_site_memos for insert to authenticated
 with check (created_by=auth.uid() and public.hoho_site_access(project_id));
create index hoho_site_memos_project_trade_date on public.hoho_site_memos(project_id,trade,created_at desc);
create function public.hoho_site_estimate_trades(project_key text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare p jsonb; e jsonb; lines jsonb; est_id text; source text; result jsonb;
begin
 if auth.uid() is null or not public.hoho_site_access(project_key) then raise insufficient_privilege; end if;
 select payload into p from public.hoho_records where category='receptions' and parent_id='' and record_id=project_key and coalesce(payload->>'isDeleted','false')<>'true';
 est_id:=btrim(coalesce(p->>'contractEstimate',''));
 if est_id='' then return jsonb_build_object('source','none','trades','[]'::jsonb); end if;
 if p->'contractEstimateSnapshot'->>'estimateId'=est_id and jsonb_typeof(p->'contractEstimateSnapshot'->'estimate'->'estimateLines')='array' then
   e:=p->'contractEstimateSnapshot'->'estimate'; source:='snapshot';
 else
   select payload into e from public.hoho_records where category='estimates' and parent_id='' and record_id=est_id and payload->>'receptionId'=project_key and coalesce(payload->>'isDeleted','false')<>'true' and coalesce(payload->>'isTestEstimate','false')<>'true';
   source:='linked';
 end if;
 lines:=e->'estimateLines';
 if jsonb_typeof(lines) is distinct from 'array' then return jsonb_build_object('source','none','trades','[]'::jsonb); end if;
 select coalesce(jsonb_agg(jsonb_build_object('trade',g.trade,'items',g.items) order by g.first_position),'[]'::jsonb) into result
 from (select btrim(l.v->>'group') as trade,count(*) as items,min(l.ord) as first_position
       from jsonb_array_elements(lines) with ordinality l(v,ord)
       where jsonb_typeof(l.v)='object' and coalesce(l.v->>'isExcluded','false')<>'true'
         and char_length(btrim(coalesce(l.v->>'group',''))) between 1 and 80
         and btrim(l.v->>'group')<>'전체'
       group by btrim(l.v->>'group')) g;
 return jsonb_build_object('source',source,'trades',result);
end $$;
revoke all on function public.hoho_site_estimate_trades(text) from public,anon,authenticated;
grant execute on function public.hoho_site_estimate_trades(text) to authenticated;
notify pgrst,'reload schema';