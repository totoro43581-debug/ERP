create or replace function public.hoho_trade_save(expected integer, items jsonb, rules jsonb)
returns integer language plpgsql security definer set search_path='' as $$
declare rule jsonb; item_code text; next_revision integer; role_key text; cat text; pref text; old_rules jsonb;
begin
 if auth.uid() is null or not public.hoho_access() or not exists(
   select 1 from public.hoho_staff where id=auth.uid() and active and staff_role in ('최고관리자','부관리자')
 ) then raise insufficient_privilege; end if;
 if jsonb_typeof(rules) is distinct from 'object' or octet_length(rules::text)>1000000 then raise exception 'invalid item rules'; end if;
 select item_rules into old_rules from public.hoho_trade_catalog where id=1;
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
  foreach role_key in array array['work','supply'] loop
   if (rule ? (role_key||'VendorCategory') and jsonb_typeof(rule->(role_key||'VendorCategory')) is distinct from 'string')
     or (rule ? (role_key||'VendorId') and jsonb_typeof(rule->(role_key||'VendorId')) is distinct from 'string')
     then raise exception 'invalid vendor rule'; end if;
   cat:=coalesce(rule->>(role_key||'VendorCategory'),'');
   pref:=coalesce(rule->>(role_key||'VendorId'),'');
   if length(cat)>200 or length(pref)>200 or (cat='' and pref<>'') then raise exception 'invalid vendor rule'; end if;
   if cat<>'' and (
      cat is distinct from coalesce(old_rules->item_code->>(role_key||'VendorCategory'),'')
      or rule->>'tradeCode' is distinct from old_rules->item_code->>'tradeCode'
   ) and not exists(select 1 from jsonb_array_elements(items) g
     where g->>'code'=rule->>'tradeCode' and (g->'aliases') ? cat)
     then raise exception 'vendor category must belong to trade'; end if;
   if pref<>'' and (
      pref is distinct from coalesce(old_rules->item_code->>(role_key||'VendorId'),'')
      or cat is distinct from coalesce(old_rules->item_code->>(role_key||'VendorCategory'),'')
   ) and not exists(select 1 from public.hoho_records r
     where r.category='receptions' and r.parent_id='' and r.record_id=pref
       and r.payload->>'isVendor'='true' and coalesce(r.payload->>'isDeleted','false')<>'true'
       and r.payload->>'status'='승인' and r.payload->>'category'=cat
       and btrim(coalesce(r.payload->>'vendorName',''))<>'')
     then raise exception 'invalid preferred vendor'; end if;
  end loop;
 end loop;
 next_revision:=public.hoho_trade_save(expected,items);
 update public.hoho_trade_catalog set item_rules=rules where id=1 and revision=next_revision;
 return next_revision;
end $$;
revoke all on function public.hoho_trade_save(integer,jsonb,jsonb) from public,anon;
grant execute on function public.hoho_trade_save(integer,jsonb,jsonb) to authenticated;

-- Only expose approved business names and classification, never bank/account or personal fields.
create or replace function public.hoho_approved_vendor_choices()
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 if auth.uid() is null or not public.hoho_access() then raise insufficient_privilege; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',r.record_id,'name',r.payload->>'vendorName','category',r.payload->>'category') order by r.payload->>'vendorName',r.record_id),'[]'::jsonb)
 into result from public.hoho_records r
 where r.category='receptions' and r.parent_id='' and r.payload->>'isVendor'='true'
   and coalesce(r.payload->>'isDeleted','false')<>'true' and r.payload->>'status'='승인'
   and btrim(coalesce(r.payload->>'vendorName',''))<>'' and btrim(coalesce(r.payload->>'category',''))<>'';
 return result;
end $$;
revoke all on function public.hoho_approved_vendor_choices() from public,anon,authenticated;
grant execute on function public.hoho_approved_vendor_choices() to authenticated;
notify pgrst,'reload schema';
