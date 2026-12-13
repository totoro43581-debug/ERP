begin;
create table public.hoho_staff (
 id uuid primary key references auth.users(id),
 display_name text not null check (btrim(display_name) <> ''),
 active boolean not null default true
);
create table public.hoho_receptions (
 id uuid primary key default gen_random_uuid(),
 customer_name text not null check (length(btrim(customer_name)) between 1 and 100),
 project text not null default '',
 branch text, phone1 text, reservation_at timestamptz, consult_method text, memo text,
 created_at timestamptz not null default now(),
 created_by uuid not null default auth.uid() references public.hoho_staff(id)
);
create index hoho_recent on public.hoho_receptions(created_at desc,id desc);
create index hoho_creator on public.hoho_receptions(created_by);
alter table public.hoho_staff enable row level security;
alter table public.hoho_receptions enable row level security;
revoke all on public.hoho_staff,public.hoho_receptions from public,anon,authenticated;
grant select on public.hoho_staff,public.hoho_receptions to authenticated;
grant insert(customer_name,project,branch,phone1,reservation_at,consult_method,memo)
 on public.hoho_receptions to authenticated;
create policy self_active on public.hoho_staff for select to authenticated
 using (id=(select auth.uid()) and active);
create policy staff_read on public.hoho_receptions for select to authenticated
 using (exists(select 1 from public.hoho_staff where id=(select auth.uid())));
create policy staff_create on public.hoho_receptions for insert to authenticated
 with check (created_by=(select auth.uid()) and exists(select 1 from public.hoho_staff where id=(select auth.uid())));
commit;
