begin;
alter table public.hoho_project_expenses add column deleted_at timestamptz, add column deleted_by uuid;
create or replace function public.hoho_expense_read(project_key text default null)
returns table(id uuid, project_id text, project_name text, contract_no text, category text, vendor_name text, supply bigint, memo text, expense_date date)
language plpgsql security definer set search_path='' as $$
begin
 if not public.hoho_access() then raise insufficient_privilege; end if;
 if project_key is null and not exists(select 1 from public.hoho_staff where hoho_staff.id=auth.uid() and staff_role in ('최고관리자','부관리자')) then raise insufficient_privilege; end if;
 return query select e.id,e.project_id,coalesce(p.payload->>'project',p.payload->>'projectName',''),coalesce(p.payload->>'contractNo',''),e.category,e.vendor_name,e.supply,e.memo,e.expense_date
 from public.hoho_project_expenses e join public.hoho_records p on p.category='receptions' and p.parent_id='' and p.record_id=e.project_id
 where e.deleted_at is null and ((project_key is null and e.expense_date is not null) or e.project_id=project_key) and coalesce(p.payload->>'isDeleted','false')<>'true'
 order by e.expense_date desc nulls first,e.created_at desc,e.id;
end $$;
create or replace function public.hoho_expense_save(project_key text, entries jsonb)
returns void language plpgsql security definer set search_path='' as $$
declare a jsonb; v jsonb; existing public.hoho_project_expenses%rowtype;
begin
 if not public.hoho_access() then raise insufficient_privilege; end if;
 if not exists(select 1 from public.hoho_records p where p.category='receptions' and p.parent_id='' and p.record_id=project_key and p.payload->>'status' in ('contract','construct','done') and coalesce(p.payload->>'isDeleted','false')<>'true') then raise exception 'invalid project'; end if;
 if jsonb_typeof(entries)<>'array' or jsonb_array_length(entries) not between 1 and 500 then raise exception 'invalid entries'; end if;
 for a in select * from jsonb_array_elements(entries) loop
  select payload into v from public.hoho_records where category='receptions' and parent_id='' and record_id=a->>'vendorId' and payload->>'isVendor'='true' and coalesce(payload->>'isDeleted','false')<>'true';
  if v is null or coalesce(v->>'vendorName','')='' or coalesce(v->>'category','')='' then raise exception 'invalid vendor'; end if;
  insert into public.hoho_project_expenses(id,project_id,vendor_id,category,vendor_name,supply,memo,expense_date)
  values((a->>'id')::uuid,project_key,a->>'vendorId',v->>'category',v->>'vendorName',(a->>'supply')::bigint,coalesce(a->>'memo',''),(a->>'date')::date)
  on conflict(id) do nothing;
  select * into strict existing from public.hoho_project_expenses where id=(a->>'id')::uuid;
  if existing.deleted_at is not null or existing.project_id<>project_key or existing.created_by<>auth.uid() or existing.vendor_id<>a->>'vendorId' or existing.supply<>(a->>'supply')::bigint or existing.memo<>coalesce(a->>'memo','') or existing.expense_date is distinct from (a->>'date')::date then raise exception 'expense conflict'; end if;
 end loop;
end $$;
create or replace function public.hoho_expense_confirm_date(project_key text, expense_key uuid, confirmed_date date)
returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.hoho_access() then raise insufficient_privilege; end if;
 if confirmed_date is null then raise exception 'date required'; end if;
 if not exists(select 1 from public.hoho_records p where p.category='receptions' and p.parent_id='' and p.record_id=project_key and p.payload->>'status' in ('contract','construct','done') and coalesce(p.payload->>'isDeleted','false')<>'true') then raise exception 'invalid project'; end if;
 update public.hoho_project_expenses e set expense_date=confirmed_date
 where e.id=expense_key and e.project_id=project_key and e.expense_date is null and e.deleted_at is null
 and (e.created_by=auth.uid() or exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.staff_role in ('최고관리자','부관리자')));
 if not found then raise exception 'expense already confirmed or permission denied'; end if;
end $$;
revoke all on function public.hoho_expense_confirm_date(text,uuid,date) from public,anon;
grant execute on function public.hoho_expense_confirm_date(text,uuid,date) to authenticated;
create or replace function public.hoho_expense_delete(project_key text, expense_key uuid)
returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.hoho_access() then raise insufficient_privilege; end if;
 update public.hoho_project_expenses e set deleted_at=now(), deleted_by=auth.uid()
 where e.id=expense_key and e.project_id=project_key and e.expense_date is not null and e.deleted_at is null
 and (e.created_by=auth.uid() or exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.staff_role in ('최고관리자','부관리자')))
 and exists(select 1 from public.hoho_records p where p.category='receptions' and p.parent_id='' and p.record_id=project_key and p.payload->>'status' in ('contract','construct','done') and coalesce(p.payload->>'isDeleted','false')<>'true');
 if not found then raise exception 'expense not deletable'; end if;
end $$;
revoke all on function public.hoho_expense_delete(text,uuid) from public,anon;
grant execute on function public.hoho_expense_delete(text,uuid) to authenticated;
notify pgrst,'reload schema';
commit;
