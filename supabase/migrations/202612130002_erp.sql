-- HOHO ERP 전용 프로젝트에서 SQL Editor로 한 번 실행합니다.
-- 기존 직원과 테스트 접수는 보존합니다. 최초 관리자 지정은 별도입니다.
begin;
create table if not exists public.hoho_staff(
 id uuid primary key references auth.users(id) on delete cascade,
 display_name text not null check(btrim(display_name)<>''),
 active boolean not null default false
);
alter table public.hoho_staff add column if not exists profile jsonb not null default '{}';
alter table public.hoho_staff add column if not exists staff_role text not null default '매니저(승인)';
alter table public.hoho_staff alter column active set default false;
alter table public.hoho_staff enable row level security;
revoke all on public.hoho_staff from public,anon,authenticated;
create table if not exists public.hoho_records(
 category text not null check(category in ('receptions','consultations','consultationLogs','holidays','estimates')),
 parent_id text not null default '',
 record_id text not null,
 payload jsonb not null check(jsonb_typeof(payload)='object'),
 created_at timestamptz not null default now(),
 created_by uuid not null,
 primary key(category,parent_id,record_id),
 check((category='consultationLogs')=(parent_id<>''))
);
alter table public.hoho_records enable row level security;
revoke all on public.hoho_records from public,anon,authenticated;
create index if not exists hoho_records_by_time on public.hoho_records(category,parent_id,created_at desc);
do $$
begin
 if to_regclass('public.hoho_receptions') is not null then
  insert into public.hoho_records(category,record_id,payload,created_at,created_by)
  select 'receptions',id::text,jsonb_build_object('id',id,'customerName',customer_name,
   'project',project,'branch',branch,'phone1',phone1,'reservationDateTime',reservation_at,
   'consultMethod',consult_method,'memo',memo,'createdAt',jsonb_build_object('_hoho_date',created_at),
   'isDeleted',false),created_at,created_by from public.hoho_receptions
  on conflict do nothing;
  revoke all on public.hoho_receptions from public,anon,authenticated;
  revoke insert(customer_name,project,branch,phone1,reservation_at,consult_method,memo)
   on public.hoho_receptions from authenticated;
 end if;
end $$;

-- Auth 가입 정보 중 이름만 사용합니다. 사용자가 제출한 권한 값은 무시합니다.
create or replace function public.hoho_new_staff() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 insert into public.hoho_staff(id,display_name,active,staff_role)
 values(new.id,coalesce(nullif(btrim(new.raw_user_meta_data->>'name'),''),new.email,'신규 직원'),false,'승인대기')
 on conflict do nothing;
 return new;
end $$;
revoke all on function public.hoho_new_staff() from public,anon,authenticated;
drop trigger if exists hoho_signup on auth.users;
create trigger hoho_signup after insert on auth.users for each row execute function public.hoho_new_staff();
insert into public.hoho_staff(id,display_name,active,staff_role)
 select id,coalesce(nullif(btrim(raw_user_meta_data->>'name'),''),email,'신규 직원'),false,'승인대기'
 from auth.users on conflict do nothing;

create or replace function public.hoho_access() returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.hoho_staff where id=auth.uid() and active
 and staff_role not in ('승인대기','미승인'))
$$;

create or replace function public.hoho_read(kind text,parent text,item text,after_date timestamptz,
 before_date timestamptz,deleted boolean,sorting text,skip_rows int,take_rows int)
returns table(id text,payload jsonb)
language plpgsql stable security definer set search_path='' as $$
declare admin_ok boolean;
begin
 if not public.hoho_access() then raise insufficient_privilege; end if;
 if kind='users' then
  select s.staff_role in ('최고관리자','부관리자') into admin_ok from public.hoho_staff s where s.id=auth.uid();
  return query select s.id::text,
   (case when admin_ok or s.id=auth.uid() then s.profile||jsonb_build_object('email',coalesce(s.profile->>'email',u.email),'role',s.staff_role)
    else jsonb_build_object('managerColor',s.profile->>'managerColor') end)
    ||jsonb_build_object('name',s.display_name,'displayName',s.display_name,'uid',s.id,'isActive',s.active,
     'isAdmin',s.staff_role in ('최고관리자','부관리자'),'createdAt',jsonb_build_object('_hoho_date',u.created_at))
   from public.hoho_staff s join auth.users u on u.id=s.id
   where (admin_ok or s.active) and (item is null or s.id::text=item)
   order by u.created_at desc,s.id limit least(500,greatest(1,take_rows)) offset greatest(0,skip_rows);
 else
  return query select r.record_id,r.payload from public.hoho_records r
   where r.category=kind and r.parent_id=coalesce(parent,'') and (item is null or r.record_id=item)
   and (deleted is null or coalesce(r.payload->'isDeleted','false'::jsonb)=to_jsonb(deleted))
   and (after_date is null or (r.payload#>>'{date,_hoho_date}')::timestamptz>=after_date)
   and (before_date is null or (r.payload#>>'{date,_hoho_date}')::timestamptz<=before_date)
   order by case when sorting='deletedAt' then r.payload#>>'{deletedAt,_hoho_date}' end desc,
   r.created_at desc,r.record_id limit least(500,greatest(1,take_rows)) offset greatest(0,skip_rows);
 end if;
end $$;

create or replace function public.hoho_write(actions jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a jsonb; k text; p text; i text; op text; d jsonb; actor text; ids jsonb:='[]'; target_role text;
begin
 if not public.hoho_access() then raise insufficient_privilege; end if;
 select staff_role into strict actor from public.hoho_staff where id=auth.uid();
 if jsonb_array_length(actions)>500 then raise exception 'batch too large'; end if;
 for a in select * from jsonb_array_elements(actions) loop
  k:=a->>'kind'; p:=coalesce(a->>'parent',''); op:=a->>'op'; i:=a->>'id';
  if op='add' then i:=gen_random_uuid()::text; end if;
  if coalesce(i,'')='' or jsonb_typeof(a->'data') is distinct from 'object' then raise exception 'invalid data'; end if;
  select coalesce(jsonb_object_agg(key,case when value='{"_hoho_server":true}'::jsonb then
    jsonb_build_object('_hoho_date',now()) else value end),'{}') into d from jsonb_each(a->'data');
  if k='users' then
   if actor not in ('최고관리자','부관리자') or op is distinct from 'merge' then raise insufficient_privilege; end if;
   select staff_role into strict target_role from public.hoho_staff where id=i::uuid for update;
   if actor='부관리자' and (target_role in ('최고관리자','부관리자') or d->>'role' in ('최고관리자','부관리자')) then raise insufficient_privilege; end if;
   if coalesce(d->>'role','') not in ('승인대기','미승인','파트너','매니저(승인)','총괄매니저','부관리자','최고관리자') then raise exception 'invalid role'; end if;
   if i::uuid=auth.uid() and (d->>'role'<>actor or (d->>'isActive')::boolean is not true) then raise exception '본인의 관리자 권한을 변경할 수 없습니다'; end if;
   update public.hoho_staff set display_name=d->>'name',staff_role=d->>'role',
    active=coalesce((d->>'isActive')::boolean,false) and d->>'role' not in ('승인대기','미승인'),
    profile=profile||(d-array['role','isActive','isAdmin','uid','name']) where id=i::uuid;
  else
   if k='holidays' and actor not in ('최고관리자','부관리자') then raise insufficient_privilege; end if;
   if k='consultationLogs' and not exists(select 1 from public.hoho_records where category='receptions' and record_id=p) then raise exception 'missing reception'; end if;
   if op='add' or (op='merge' and k='holidays') then
    insert into public.hoho_records(category,parent_id,record_id,payload,created_by)
     values(k,p,i,d||jsonb_build_object('id',i),auth.uid())
     on conflict(category,parent_id,record_id) do update set payload=public.hoho_records.payload||excluded.payload;
   elsif op='update' then
    update public.hoho_records set payload=payload||(d-'id')
    where category=k and parent_id=p and record_id=i
      and (k<>'receptions' or not (a ? 'expectedPayload') or payload=a->'expectedPayload');
    if not found then
      if k='receptions' and a ? 'expectedPayload' then
        raise exception 'RECEPTION_CONFLICT';
      end if;
      raise exception 'missing record';
    end if;
   elsif op='delete' and actor in ('최고관리자','부관리자') then
    delete from public.hoho_records where category=k and parent_id=p and record_id=i and payload->'isDeleted'='true'::jsonb;
    if not found then raise exception '휴지통에서만 삭제할 수 있습니다'; end if;
    if k='receptions' then delete from public.hoho_records where category='consultationLogs' and parent_id=i; end if;
   else raise insufficient_privilege;
   end if;
  end if;
  ids:=ids||jsonb_build_array(i);
 end loop;
 return ids;
end $$;
revoke all on function public.hoho_access(), public.hoho_read(text,text,text,timestamptz,timestamptz,boolean,text,int,int), public.hoho_write(jsonb) from public,anon;
grant execute on function public.hoho_access(), public.hoho_read(text,text,text,timestamptz,timestamptz,boolean,text,int,int), public.hoho_write(jsonb) to authenticated;
notify pgrst,'reload schema';
commit;
