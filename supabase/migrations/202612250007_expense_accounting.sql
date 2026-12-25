begin;
alter table public.hoho_project_expenses add column paid boolean not null default false, add column reported boolean not null default false, add column planned_date date, add column accounting_note text not null default '', add column accounting_revision integer not null default 0;
create table public.hoho_expense_accounting_log(id bigint generated always as identity primary key, expense_id uuid not null references public.hoho_project_expenses(id), actor uuid not null, changed_at timestamptz not null default now(), field text not null, before_value jsonb, after_value jsonb);
alter table public.hoho_expense_accounting_log enable row level security;
revoke all on public.hoho_expense_accounting_log from public,anon,authenticated;
drop function public.hoho_expense_read(text);
create or replace function public.hoho_expense_read(project_key text default null)
returns table(id uuid, project_id text, project_name text, contract_no text, category text, vendor_name text, supply bigint, memo text, expense_date date, accounting_color text, can_delete boolean, paid boolean, reported boolean, planned_date date, registered_at timestamptz, accounting_note text, accounting_revision integer)
language plpgsql security definer set search_path='' as $$
begin
 if not public.hoho_access() then raise insufficient_privilege; end if;
 if project_key is null and not exists(select 1 from public.hoho_staff where hoho_staff.id=auth.uid() and staff_role in ('최고관리자','부관리자')) then raise insufficient_privilege; end if;
 return query select e.id,e.project_id,coalesce(p.payload->>'project',p.payload->>'projectName',''),coalesce(p.payload->>'contractNo',''),e.category,e.vendor_name,e.supply,e.memo,e.expense_date,e.accounting_color,(exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.staff_role='최고관리자') or (e.created_by=auth.uid() and e.accounting_color is null and not e.paid and not e.reported and e.planned_date is null)),e.paid,e.reported,e.planned_date,e.created_at,e.accounting_note,e.accounting_revision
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
 where e.id=expense_key and e.project_id=project_key  and e.deleted_at is null and not e.paid and not e.reported
 and (exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.staff_role='최고관리자') or (e.created_by=auth.uid() and e.accounting_color is null and not e.paid and not e.reported and e.planned_date is null))
 and exists(select 1 from public.hoho_records p where p.category='receptions' and p.parent_id='' and p.record_id=project_key and p.payload->>'status' in ('contract','construct','done') and coalesce(p.payload->>'isDeleted','false')<>'true');
 if not found then raise exception 'expense not deletable'; end if;
end $$;
revoke all on function public.hoho_expense_delete(text,uuid) from public,anon;
grant execute on function public.hoho_expense_delete(text,uuid) to authenticated;


create or replace function public.hoho_expense_accounting(expense_key uuid, expected integer, field_key text, new_value jsonb) returns void language plpgsql security definer set search_path='' as $$
declare e public.hoho_project_expenses%rowtype; prior jsonb;
begin
 if auth.uid() is null or not public.hoho_access() or not exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.active and s.staff_role in ('최고관리자','부관리자')) then raise insufficient_privilege; end if;
 select * into e from public.hoho_project_expenses where id=expense_key and deleted_at is null and expense_date is not null for update;
 if not found or expected is distinct from e.accounting_revision then raise exception 'expense changed'; end if;
 case field_key
 when 'paid' then
  if jsonb_typeof(new_value) is distinct from 'boolean' then raise exception 'invalid value'; end if;
  prior=to_jsonb(e.paid); e.paid=(new_value#>>'{}')::boolean;
 when 'reported' then
  if jsonb_typeof(new_value) is distinct from 'boolean' then raise exception 'invalid value'; end if;
  prior=to_jsonb(e.reported); e.reported=(new_value#>>'{}')::boolean;
 when 'accounting_color' then
  if e.paid or (new_value#>>'{}') is null or (new_value#>>'{}') not in ('black','gray','blue','yellow') then raise exception 'invalid color'; end if;
  prior=to_jsonb(e.accounting_color); e.accounting_color=new_value#>>'{}';
 when 'planned_date' then
  prior=to_jsonb(e.planned_date); e.planned_date=(new_value#>>'{}')::date;
 when 'accounting_note' then
  if jsonb_typeof(new_value) is distinct from 'string' or length(new_value#>>'{}')>2000 then raise exception 'invalid note'; end if;
  prior=to_jsonb(e.accounting_note); e.accounting_note=new_value#>>'{}';
 else raise exception 'invalid field';
 end case;
 update public.hoho_project_expenses set paid=e.paid,reported=e.reported,accounting_color=e.accounting_color,planned_date=e.planned_date,accounting_note=e.accounting_note,accounting_revision=e.accounting_revision+1 where id=e.id;
 insert into public.hoho_expense_accounting_log(expense_id,actor,field,before_value,after_value) values(e.id,auth.uid(),field_key,prior,new_value);
end $$;
revoke all on function public.hoho_expense_accounting(uuid,integer,text,jsonb) from public,anon;
grant execute on function public.hoho_expense_accounting(uuid,integer,text,jsonb) to authenticated;
revoke all on function public.hoho_expense_color(text,uuid,text) from public,anon,authenticated;
notify pgrst,'reload schema';
commit;