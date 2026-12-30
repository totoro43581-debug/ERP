create or replace function public.hoho_trade_save(expected integer, items jsonb, rules jsonb)
returns integer language plpgsql security definer set search_path='' as $$
declare rule jsonb; item_code text; next_revision integer;
begin
 if auth.uid() is null or not public.hoho_access() or not exists(
   select 1 from public.hoho_staff where id=auth.uid() and active and staff_role in ('최고관리자','부관리자')
 ) then raise insufficient_privilege; end if;
 if jsonb_typeof(rules) is distinct from 'object' or octet_length(rules::text)>1000000 then raise exception 'invalid item rules'; end if;
 for item_code,rule in select key,value from jsonb_each(rules) loop
  if item_code !~ '^[0-9]{2,6}-[0-9]{3,6}$' or jsonb_typeof(rule) is distinct from 'object'
    or coalesce(rule->>'mode','') not in ('auto','fixed','choose','none')
    or jsonb_typeof(rule->'rooms') is distinct from 'array'
    or jsonb_typeof(rule->'category') is distinct from 'string'
    or jsonb_typeof(rule->'part') is distinct from 'string'
    or length(rule->>'category')>100 or length(rule->>'part')>100
    then raise exception 'invalid item rule'; end if;
  if jsonb_array_length(rule->'rooms')>20 or exists(
    select 1 from jsonb_array_elements(rule->'rooms') r
    where jsonb_typeof(r) is distinct from 'string' or length(trim(r#>>'{}')) not between 1 and 30 or r#>>'{}'='미지정'
  ) then raise exception 'invalid rule rooms'; end if;
  if (rule->>'mode'='fixed' and jsonb_array_length(rule->'rooms')=0)
     or (rule->>'mode'<>'fixed' and jsonb_array_length(rule->'rooms')<>0)
     or (rule->>'mode' in ('auto','none') and (rule->>'category'<>'' or rule->>'part'<>''))
     or ((rule->>'category'='')<>(rule->>'part'=''))
     then raise exception 'invalid rule configuration'; end if;
  if rule ? 'tradeCode' and (
    jsonb_typeof(rule->'tradeCode') is distinct from 'string'
    or (rule->>'tradeCode'<>'' and not exists(
      select 1 from jsonb_array_elements(items) g where g->>'code'=rule->>'tradeCode'
    ))
  ) then raise exception 'invalid item trade code'; end if;
 end loop;
 next_revision:=public.hoho_trade_save(expected,items);
 update public.hoho_trade_catalog set item_rules=rules where id=1 and revision=next_revision;
 return next_revision;
end $$;
revoke all on function public.hoho_trade_save(integer,jsonb,jsonb) from public,anon;
grant execute on function public.hoho_trade_save(integer,jsonb,jsonb) to authenticated;
