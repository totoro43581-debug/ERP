create or replace function public.hoho_material_can_manage() returns boolean language sql stable security definer set search_path='' as $$ select auth.uid() is not null and public.hoho_access() and exists(select 1 from public.hoho_staff s where s.id=auth.uid() and s.active and s.staff_role='최고관리자') $$;
revoke all on function public.hoho_material_can_manage() from public,anon;
grant execute on function public.hoho_material_can_manage() to authenticated;
alter policy category_insert on public.hoho_material_categories with check ((select public.hoho_material_can_manage()));
alter policy material_insert on public.hoho_material_products with check ((select public.hoho_material_can_manage()));
alter policy material_update on public.hoho_material_products using ((select public.hoho_material_can_manage())) with check ((select public.hoho_material_can_manage()));