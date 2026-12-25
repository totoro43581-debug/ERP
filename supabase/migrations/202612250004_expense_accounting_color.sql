begin;
alter table public.hoho_project_expenses add column accounting_color text check(accounting_color in ('black','gray','blue','yellow'));
drop function public.hoho_expense_read(text);
create or replace function public.hoho_expense_read(project_key text default null)
returns table(id uuid, project_id text, project_name text, contract_no text, category text, vendor_name text, supply bigint, memo text, expense_date date, accounting_color text, can_delete boolean)
language plpgsql security definer set search_path='' as $$
begin
 if not public.hoho_access() then raise insufficient_privilege; end if;
 if project_key is null and not exists(select 1 from public.hoho_staff where hoho_staff.id=auth.uid() and staff_role in ('최고관리자','부관리자')) then raise insufficient_privilege; end if;
 return query select e.id,e.project_id,coalesce(p.payload->>'project',p.payload->>'projectName',''),coalesce(p.payload->>'contractNo',''),e.category,e.vendor_name,e.supply,e.memo,e.expense_date,e.accounting_color,(exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.staff_role='최고관리자') or (e.created_by=auth.uid() and e.accounting_color is null))
 from public.hoho_project_expenses e join public.hoho_records p on p.category='receptions' and p.parent_id='' and p.record_id=e.project_id
 where e.deleted_at is null and ((project_key is null and e.expense_date is not null) or e.project_id=project_key) and coalesce(p.payload->>'isDeleted','false')<>'true'
 order by e.expense_date desc nulls first,e.created_at desc,e.id;
end $$;

revoke all on function public.hoho_expense_read(text) from public,anon;
grant execute on function public.hoho_expense_read(text) to authenticated;
create or replace function public.hoho_expense_delete(project_key text, expense_key uuid)
returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.hoho_access() then raise insufficient_privilege; end if;
 update public.hoho_project_expenses e set deleted_at=now(), deleted_by=auth.uid()
 where e.id=expense_key and e.project_id=project_key  and e.deleted_at is null
 and (exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.staff_role='최고관리자') or (e.created_by=auth.uid() and e.accounting_color is null))
 and exists(select 1 from public.hoho_records p where p.category='receptions' and p.parent_id='' and p.record_id=project_key and p.payload->>'status' in ('contract','construct','done') and coalesce(p.payload->>'isDeleted','false')<>'true');
 if not found then raise exception 'expense not deletable'; end if;
end $$;
revoke all on function public.hoho_expense_delete(text,uuid) from public,anon;
grant execute on function public.hoho_expense_delete(text,uuid) to authenticated;

create or replace function public.hoho_expense_color(project_key text, expense_key uuid, color_key text)
returns void language plpgsql security definer set search_path='' as $$
begin
 if not public.hoho_access() or not exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.staff_role in ('최고관리자','부관리자')) then raise insufficient_privilege; end if;
 if color_key is null or color_key not in ('black','gray','blue','yellow') then raise exception 'invalid color'; end if;
 update public.hoho_project_expenses e set accounting_color=color_key where e.id=expense_key and e.project_id=project_key and e.deleted_at is null and e.expense_date is not null;
 if not found then raise exception 'expense unavailable'; end if;
end $$;
revoke all on function public.hoho_expense_color(text,uuid,text) from public,anon;
grant execute on function public.hoho_expense_color(text,uuid,text) to authenticated;
notify pgrst,'reload schema';
commit;