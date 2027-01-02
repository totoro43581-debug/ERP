-- Read a single consistent snapshot of stored project information.
create function public.hoho_project_dashboard_read(project_key text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare finance jsonb; p jsonb; operations jsonb; schedule_summary jsonb; material_summary jsonb; order_summary jsonb; site_summary jsonb;
begin
 -- Reuse the settlement authorization and test-project exclusion.
 finance:=public.hoho_project_settlement_read(project_key);
 if finance->>'isTestProject'='true' then return jsonb_build_object('isTestProject',true); end if;
 select payload into p from public.hoho_records where category='receptions' and parent_id='' and record_id=project_key
   and coalesce(payload->>'isDeleted','false')<>'true';
 -- Operational data uses the existing site authorization, not a broader finance role.
 if public.hoho_site_access(project_key) then
   with schedule_rows as (
     select s.v,
       (upper(coalesce(s.v->>'vendorId','')) like 'TEST-%'
        or upper(ltrim(coalesce(s.v->>'vendorName',''))) like '[TEST]%'
        or exists(select 1 from public.hoho_records r where r.category='receptions' and r.parent_id='' and r.record_id=s.v->>'vendorId' and public.hoho_finance_test_record(r.record_id,r.payload))) as test_vendor,
       exists(select 1 from public.hoho_records r where r.category='receptions' and r.parent_id='' and r.record_id=s.v->>'vendorId'
        and r.payload->>'isVendor'='true' and r.payload->>'status'='승인' and coalesce(r.payload->>'isDeleted','false')<>'true'
        and not public.hoho_finance_test_record(r.record_id,r.payload)) as approved_vendor
     from jsonb_array_elements(case when jsonb_typeof(p->'scheduleList')='array' then p->'scheduleList' else '[]'::jsonb end) s(v)
     where jsonb_typeof(s.v)='object'
   )
   select jsonb_build_object('count',count(*),
     'assigned',count(*) filter(where approved_vendor and not test_vendor),
     'testAssigned',count(*) filter(where test_vendor),
     'needsVendor',count(*) filter(where not test_vendor and not approved_vendor))
   into schedule_summary from schedule_rows;
   select jsonb_build_object('revision',m.revision,'rooms',jsonb_array_length(m.room_names),
     'selectedRows',(select count(*) from jsonb_array_elements(m.material_rows) x where btrim(coalesce(x->>'id',''))<>''),
     'configuredScopes',jsonb_array_length(m.material_scopes),'excludedSlots',jsonb_array_length(m.excluded_slots))
   into material_summary from public.hoho_project_materials m where m.project_id=project_key;
   with order_rows as (
     select o.id,o.estimate_item_code,
       (upper(o.vendor_id) like 'TEST-%' or upper(ltrim(o.vendor_name)) like '[TEST]%' or
       exists(select 1 from public.hoho_records r where r.category='receptions' and r.parent_id='' and r.record_id=o.vendor_id and public.hoho_finance_test_record(r.record_id,r.payload))) as test_vendor
     from public.hoho_project_orders o where o.project_id=project_key
   )
   select jsonb_build_object('count',count(*) filter(where not test_vendor),
     'testCount',count(*) filter(where test_vendor),
     'linkedItems',count(*) filter(where not test_vendor and btrim(coalesce(estimate_item_code,''))<>''),
     'linkedExpenses',count(*) filter(where not test_vendor and exists(select 1 from public.hoho_project_expenses e where e.order_id=order_rows.id and e.project_id=project_key and e.deleted_at is null and not e.is_test)))
   into order_summary from order_rows;
   select jsonb_build_object('photos',(select count(*) from public.hoho_site_photos where project_id=project_key),
     'memos',(select count(*) from public.hoho_site_memos where project_id=project_key)) into site_summary;
   operations:=jsonb_build_object('schedule',schedule_summary,'material',material_summary,'orders',order_summary,'site',site_summary);
 end if;
 return jsonb_build_object('isTestProject',false,'status',finance->>'status','operations',operations,
   'finance',finance-'tradeCatalog'-'estimateLines'-'costGroups');
end $$;
revoke all on function public.hoho_project_dashboard_read(text) from public,anon,authenticated;
grant execute on function public.hoho_project_dashboard_read(text) to authenticated;
notify pgrst,'reload schema';
