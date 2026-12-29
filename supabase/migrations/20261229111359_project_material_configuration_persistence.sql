-- Persist project material configuration while retaining the four-argument save RPC.
alter table public.hoho_project_materials
  add column if not exists material_scopes jsonb,
  add column if not exists excluded_slots jsonb;

create or replace function public.hoho_project_material_read(project_key text)
returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare result jsonb;
begin
  if auth.uid() is null or not public.hoho_access() then raise insufficient_privilege; end if;
  if not exists(select 1 from public.hoho_records p where p.category='receptions' and p.parent_id='' and p.record_id=project_key and p.payload->>'status' in ('contract','construct','done') and coalesce(p.payload->>'isDeleted','false')<>'true') then raise exception 'invalid project'; end if;
  select jsonb_build_object('rows',m.material_rows,'rooms',m.room_names,'revision',m.revision,
    'material_scopes',coalesce(m.material_scopes,'[]'::jsonb),'excluded_slots',coalesce(m.excluded_slots,'[]'::jsonb))
    into result from public.hoho_project_materials m where m.project_id=project_key;
  return coalesce(result,jsonb_build_object('rows','[]'::jsonb,'rooms','[]'::jsonb,'revision',0,
    'material_scopes','[]'::jsonb,'excluded_slots','[]'::jsonb));
end $function$;

create or replace function public.hoho_project_material_save(
  project_key text, expected_revision integer, material_rows jsonb, room_names jsonb,
  material_scopes jsonb, excluded_slots jsonb)
returns integer language plpgsql security definer set search_path to ''
as $function$
declare next_revision integer;
begin
  -- Retain existing project/auth guard and legacy row/room validation.
  perform public.hoho_project_material_read(project_key);
  if material_scopes is null or excluded_slots is null
    or jsonb_typeof(material_scopes)<>'array' or jsonb_typeof(excluded_slots)<>'array'
    then raise exception 'invalid material configuration'; end if;
  if jsonb_array_length(material_scopes)>2000 or jsonb_array_length(excluded_slots)>2000
    or octet_length(material_scopes::text)>2000000 or octet_length(excluded_slots::text)>2000000
    then raise exception 'configuration input limit'; end if;
  if exists(select 1 from jsonb_array_elements(material_scopes) a
    where jsonb_typeof(a)<>'object' or coalesce(a->>'공간','')=''
      or coalesce(a->>'category','')='' or coalesce(a->>'부위','')='')
    then raise exception 'invalid material scope'; end if;
  if exists(select 1 from jsonb_array_elements(material_scopes) a
    cross join lateral jsonb_each(a) e where jsonb_typeof(e.value)<>'string')
    then raise exception 'invalid material scope value'; end if;
  if exists(select 1 from jsonb_array_elements(excluded_slots) a
    where jsonb_typeof(a)<>'string' or length(a#>>'{}') not between 1 and 1000)
    then raise exception 'invalid excluded slot'; end if;
  -- The original RPC owns the optimistic lock. Both writes commit or roll back together.
  next_revision := public.hoho_project_material_save(project_key,expected_revision,material_rows,room_names);
  update public.hoho_project_materials m
    set material_scopes=hoho_project_material_save.material_scopes,
        excluded_slots=hoho_project_material_save.excluded_slots
    where m.project_id=project_key and m.revision=next_revision;
  if not found then raise exception 'revision conflict'; end if;
  return next_revision;
end $function$;
revoke all on function public.hoho_project_material_save(text,integer,jsonb,jsonb,jsonb,jsonb) from public,anon;
grant execute on function public.hoho_project_material_save(text,integer,jsonb,jsonb,jsonb,jsonb) to authenticated,service_role;
notify pgrst, 'reload schema';
