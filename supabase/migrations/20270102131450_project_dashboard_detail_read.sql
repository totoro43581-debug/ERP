-- Read-only dashboard detail; no customer contact or bank data.
create function public.hoho_project_dashboard_detail(project_key text, section_key text, page_no integer default 0)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare f jsonb; p jsonb; rows jsonb; n integer; offset_n bigint; rooms jsonb;
begin
 f:=public.hoho_project_settlement_read(project_key);
 if f->>'isTestProject'='true' then raise exception 'test project excluded'; end if;
 if section_key not in ('contract','expense','settlement','schedule','material','order','site') or section_key is null then raise exception 'invalid section';end if;
 offset_n:=greatest(coalesce(page_no,0),0)::bigint*50;
 if section_key in ('contract','settlement') then return jsonb_build_object('finance',f);end if;
 if section_key='expense' then
   with data as (select value v,ord from jsonb_array_elements(public.hoho_expense_read_linked(project_key)) with ordinality x(value,ord)),
   page as (select v,ord from data order by ord limit 50 offset offset_n)
   select (select count(*) from data),coalesce(jsonb_agg(v order by ord),'[]'::jsonb) into n,rows from page;
 elsif not public.hoho_site_access(project_key) then raise insufficient_privilege;
 elsif section_key='schedule' then
   select payload into p from public.hoho_records where category='receptions' and parent_id='' and record_id=project_key;
   with data as (
     select jsonb_build_object('category',v->>'category','vendorName',v->>'vendorName','startDate',v->>'startDate','endDate',v->>'endDate','itemName',v->>'estimateItemName',
       'testVendor',upper(coalesce(v->>'vendorId','')) like 'TEST-%' or upper(ltrim(coalesce(v->>'vendorName',''))) like '[TEST]%' or exists(select 1 from public.hoho_records r where r.category='receptions' and r.parent_id='' and r.record_id=v->>'vendorId' and public.hoho_finance_test_record(r.record_id,r.payload)),
       'approvedVendor',exists(select 1 from public.hoho_records r where r.category='receptions' and r.parent_id='' and r.record_id=v->>'vendorId' and r.payload->>'status'='승인' and r.payload->>'isVendor'='true' and coalesce(r.payload->>'isDeleted','false')<>'true' and not public.hoho_finance_test_record(r.record_id,r.payload))) j,ord
     from jsonb_array_elements(case when jsonb_typeof(p->'scheduleList')='array' then p->'scheduleList' else '[]'::jsonb end) with ordinality x(v,ord) where jsonb_typeof(v)='object'
   ),page as(select * from data order by j->>'startDate',ord limit 50 offset offset_n)
   select (select count(*) from data),coalesce(jsonb_agg(j order by j->>'startDate',ord),'[]'::jsonb) into n,rows from page;
 elsif section_key='material' then
   select m.room_names into rooms from public.hoho_project_materials m where project_id=project_key;
   with data as(select jsonb_build_object('room',v->>'공간','category',v->>'category','part',v->>'부위','name',v->>'품목','work',v->>'작업내용','note',v->>'특이사항') j,ord from public.hoho_project_materials m cross join lateral jsonb_array_elements(m.material_rows) with ordinality x(v,ord) where m.project_id=project_key and btrim(coalesce(v->>'id',''))<>''),
   page as(select * from data order by ord limit 50 offset offset_n)
   select (select count(*) from data),coalesce(jsonb_agg(j order by ord),'[]'::jsonb) into n,rows from page;
 elsif section_key='order' then
   with data as(select jsonb_build_object('room',o.room_name,'part',o.part_name,'name',coalesce(o.material->>'품목',o.category),'vendorName',o.vendor_name,'quantity',o.quantity,'unit',o.unit,'itemName',o.estimate_item_name,'memo',o.memo) j,o.created_at,o.id from public.hoho_project_orders o where o.project_id=project_key
      and upper(o.vendor_id) not like 'TEST-%' and upper(ltrim(o.vendor_name)) not like '[TEST]%'
      and not exists(select 1 from public.hoho_records r where r.category='receptions' and r.parent_id='' and r.record_id=o.vendor_id and public.hoho_finance_test_record(r.record_id,r.payload))),
   page as(select * from data order by created_at desc,id limit 50 offset offset_n)
   select (select count(*) from data),coalesce(jsonb_agg(j order by created_at desc,id),'[]'::jsonb) into n,rows from page;
 else
   with data as(
    select jsonb_build_object('kind','memo','trade',trade,'memo',memo,'createdAt',created_at) j,created_at,id from public.hoho_site_memos where project_id=project_key
    union all
    select jsonb_build_object('kind','photo','trade',trade,'path',path,'createdAt',created_at) j,created_at,id from public.hoho_site_photos where project_id=project_key
   ),page as(select * from data order by created_at desc,id limit 50 offset offset_n)
   select (select count(*) from data),coalesce(jsonb_agg(j order by created_at desc,id),'[]'::jsonb) into n,rows from page;
 end if;
 return jsonb_build_object('rows',rows,'count',n,'rooms',rooms);
end $$;
revoke all on function public.hoho_project_dashboard_detail(text,text,integer) from public,anon,authenticated;
grant execute on function public.hoho_project_dashboard_detail(text,text,integer) to authenticated;
notify pgrst,'reload schema';
