begin;
create or replace function public.hoho_expense_read(project_key text default null)
returns table(id uuid, project_id text, project_name text, contract_no text, category text, vendor_name text, supply bigint, memo text, expense_date date, accounting_color text, can_delete boolean, paid boolean, reported boolean, planned_date date, registered_at timestamptz, accounting_note text, accounting_revision integer)
language plpgsql security definer set search_path='' as $$
begin
 if not public.hoho_access() then raise insufficient_privilege; end if;
 if project_key is null and not exists(select 1 from public.hoho_staff where hoho_staff.id=auth.uid() and staff_role in ('최고관리자','부관리자')) then raise insufficient_privilege; end if;
 return query select e.id,e.project_id,coalesce(p.payload->>'project',p.payload->>'projectName',''),coalesce(p.payload->>'contractNo',''),e.category,e.vendor_name,e.supply,e.memo,e.expense_date,e.accounting_color,(not e.paid and not e.reported and (exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.staff_role='최고관리자') or (e.created_by=auth.uid() and e.accounting_color is null and not e.paid and not e.reported and e.planned_date is null))),e.paid,e.reported,e.planned_date,e.created_at,e.accounting_note,e.accounting_revision
 from public.hoho_project_expenses e join public.hoho_records p on p.category='receptions' and p.parent_id='' and p.record_id=e.project_id
 where e.deleted_at is null and ((project_key is null and e.expense_date is not null) or e.project_id=project_key) and coalesce(p.payload->>'isDeleted','false')<>'true'
 order by e.expense_date desc nulls first,e.created_at desc,e.id;
end $$;

revoke all on function public.hoho_expense_read(text) from public,anon;
grant execute on function public.hoho_expense_read(text) to authenticated;


commit;