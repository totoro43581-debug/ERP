create table public.hoho_material_products (
 id uuid primary key default gen_random_uuid(),
 category text not null check(category in ('도배지','바닥재','필름','타일','중문','가구','주방','욕실','조명','기타')),
 manufacturer text not null check(length(trim(manufacturer)) between 1 and 120),
 product_name text not null check(length(trim(product_name)) between 1 and 120),
 model_no text not null default '' check(length(model_no)<=120),
 specification text not null default '' check(length(specification)<=500),
 note text not null default '' check(length(note)<=500),
 active boolean not null default true,
 created_at timestamptz not null default now()
);
alter table public.hoho_material_products enable row level security;
revoke all on public.hoho_material_products from public,anon,authenticated;
grant select,insert,update on public.hoho_material_products to authenticated;
create policy material_read on public.hoho_material_products for select to authenticated using ((select public.hoho_access()));
create policy material_insert on public.hoho_material_products for insert to authenticated with check ((select public.hoho_access()) and exists(select 1 from public.hoho_staff s where s.id=(select auth.uid()) and s.active and s.staff_role='최고관리자'));
create policy material_update on public.hoho_material_products for update to authenticated using ((select public.hoho_access()) and exists(select 1 from public.hoho_staff s where s.id=(select auth.uid()) and s.active and s.staff_role='최고관리자')) with check ((select public.hoho_access()) and exists(select 1 from public.hoho_staff s where s.id=(select auth.uid()) and s.active and s.staff_role='최고관리자'));
create unique index material_identity on public.hoho_material_products(category,lower(trim(manufacturer)),lower(trim(product_name)),lower(trim(model_no)));
