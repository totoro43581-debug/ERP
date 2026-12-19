-- Optional fast path for the reception screen. No changes to existing writes.
begin;
create index if not exists hoho_customer_phone
on public.hoho_records (category, (regexp_replace(coalesce(payload->>'phone1',payload->>'phone',''),'[^0-9]','','g')))
where category in ('receptions','estimates');

create or replace function public.hoho_reception_query(opts jsonb)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare
 mode_name text:=opts->>'mode';
 phone text:=opts->>'phone';
 field_name text:=opts->>'sort';
 direction boolean:=coalesce((opts->>'asc')::boolean,false);
 bucket int:=coalesce((opts->>'queue')::int,0);
 result jsonb;
begin
 if not public.hoho_access() then raise insufficient_privilege; end if;
 if mode_name in ('duplicates','estimates') then
   select jsonb_build_object('rows',coalesce(jsonb_agg(row_data order by created_at desc),'[]'::jsonb))
   into result from (
     select created_at,jsonb_build_object('id',record_id,'customerName',payload->'customerName',
       'createdAt',jsonb_build_object('_hoho_date',created_at),'estimateTotal',payload->'estimateTotal',
       'project',payload->'project','address1',payload->'address1','address2',payload->'address2',
       'memo',payload->'memo','contactState',payload->'contactState','status',payload->'status','managerId',payload->'managerId') row_data
     from public.hoho_records
     where category=case when mode_name='duplicates' then 'receptions' else 'estimates' end
       and category in ('receptions','estimates')
       and payload->>'isDeleted' is distinct from 'true' and payload->>'isVendor' is distinct from 'true'
       and ((length(phone)>=9 and regexp_replace(coalesce(payload->>'phone1',payload->>'phone',''),'[^0-9]','','g')=phone)
          or (mode_name='estimates' and (record_id=opts->>'selected' or (coalesce(opts->>'name','')<>'' and lower(payload->>'customerName')=lower(opts->>'name')))))
   ) matches;
   return result;
 end if;
 if mode_name is distinct from 'page' or bucket not between 0 and 4 then raise exception 'invalid reception filter'; end if;
 with base as (
   select record_id,created_at,payload d,
     coalesce(payload->>'status','new') stage,
     coalesce(nullif(payload->>'managerId',''),nullif(payload->>'managerName',''),nullif(payload->>'manager',''),nullif(payload->>'assigneeId',''),nullif(payload->>'assignedManagerId',''),nullif(payload->>'assigneeName',''),nullif(payload->>'assignedManagerName',''),nullif(payload->>'assigneeManagerName',''),'') not in ('','-','—','미지정') assigned,
     regexp_replace(replace(payload->>'branch','·',''),'점$','') branch
   from public.hoho_records
   where category='receptions' and parent_id=''
   and payload->>'isDeleted' is distinct from 'true' and payload->>'isVendor' is distinct from 'true'
   and to_char(created_at at time zone 'Asia/Seoul','YYYY-MM-DD') between opts->>'from' and opts->>'to'
   and strpos(coalesce(payload->>'spaceType',payload->>'type',payload->>'space',''),opts->>'space')>0
 ), matching as (
   select *,coalesce(d->>'contactState',case when stage='hold' then '보류' when stage='cancel' then '취소' when assigned then '상담전환' else '신규접수' end) contact
   from base where (opts->>'branch'='' or branch=opts->>'branch' or (opts->>'branch'='시지경산' and branch in ('시지','경산')))
   and (opts->>'q'='' or strpos(lower(concat_ws(' ',d->>'project',d->>'projectName',d->>'address1',d->>'address2',d->>'customerName',d->>'phone1',d->>'phone2',d->>'branch',d->>'managerName',d->>'contactState')),opts->>'q')>0)
 ), tagged as (
   select *,stage not in ('cancel','hold','done','contract','construct') and contact not in ('보류','취소') active from matching
 ), flags as materialized (
   select record_id,
     array[true,active and contact='신규접수' and not assigned,active and not assigned,
       active and left(d->>'reservationDateTime',10)=opts->>'today',active and contact='재연락예정'] ok,
     case when field_name='createdAt' then created_at end by_date,
     case when field_name='area' then case when d->>'area' ~ '^[0-9]+([.][0-9]+)?평?$' then replace(d->>'area','평','')::numeric else 0 end end by_area,
     case when field_name='contactState' then contact when field_name not in ('createdAt','area') then coalesce(d->>field_name,'') end by_text
   from tagged
 ), numbered as (
   select record_id,row_number() over(order by
     case when direction then by_date end,case when not direction then by_date end desc,
     case when direction then by_area end,case when not direction then by_area end desc,
     case when direction then by_text end,case when not direction then by_text end desc,record_id) n
   from flags where ok[bucket+1]
 ), page as (
   select * from numbered order by n limit least(100,greatest(1,(opts->>'limit')::int)) offset greatest(0,(opts->>'offset')::int)
 )
 select jsonb_build_object('counts',(select jsonb_build_array(count(*),count(*) filter(where ok[2]),count(*) filter(where ok[3]),count(*) filter(where ok[4]),count(*) filter(where ok[5])) from flags),
 'rows',coalesce((select jsonb_agg((r.payload||jsonb_build_object('id',r.record_id)) order by p.n)
 from page p join public.hoho_records r on r.category='receptions' and r.parent_id='' and r.record_id=p.record_id),'[]'::jsonb))
 into result;
 return result;
end $$;
revoke all on function public.hoho_reception_query(jsonb) from public,anon;
grant execute on function public.hoho_reception_query(jsonb) to authenticated;
commit;
