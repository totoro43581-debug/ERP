create or replace function public.hoho_order_read(project_key text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare source jsonb; vendors jsonb; orders jsonb; p jsonb; e jsonb; est_id text; lines jsonb; catalog jsonb;
begin
 if auth.uid() is null or not public.hoho_site_access(project_key) then raise insufficient_privilege; end if;
 source:=public.hoho_project_material_read(project_key);
 vendors:=public.hoho_approved_vendor_choices();
 select payload into p from public.hoho_records where category='receptions' and parent_id='' and record_id=project_key and coalesce(payload->>'isDeleted','false')<>'true';
 est_id:=btrim(coalesce(p->>'contractEstimate',''));
 if est_id<>'' then
   if p->'contractEstimateSnapshot'->>'estimateId'=est_id and jsonb_typeof(p->'contractEstimateSnapshot'->'estimate'->'estimateLines')='array' then
     e:=p->'contractEstimateSnapshot'->'estimate';
   else
     select payload into e from public.hoho_records where category='estimates' and parent_id='' and record_id=est_id and payload->>'receptionId'=project_key and coalesce(payload->>'isDeleted','false')<>'true' and coalesce(payload->>'isTestEstimate','false')<>'true';
   end if;
 end if;
 select coalesce(jsonb_agg(jsonb_build_object('code',v->>'code','group',v->>'group','name',v->>'name','space',v->>'space','room',v->>'room')),'[]'::jsonb) into lines
 from jsonb_array_elements(case when jsonb_typeof(e->'estimateLines')='array' then e->'estimateLines' else '[]'::jsonb end) v
 where jsonb_typeof(v)='object' and coalesce(v->>'isExcluded','false')<>'true'
   and btrim(coalesce(v->>'code',''))<>'' and btrim(coalesce(v->>'group',''))<>''
   and case when coalesce(v->>'quantity','') ~ '^[0-9]+([.][0-9]+)?$' then (v->>'quantity')::numeric>0 else false end;
 select jsonb_build_object('revision',revision,'groups',groups,'item_rules',item_rules) into catalog from public.hoho_trade_catalog where id=1;
 select coalesce(jsonb_agg(to_jsonb(o)-'created_by' order by o.created_at desc,o.id),'[]'::jsonb) into orders
 from public.hoho_project_orders o where o.project_id=project_key;
 return source||jsonb_build_object('vendors',vendors,'orders',orders,'estimate_lines',lines,'trade_catalog',catalog);
end $$;
create or replace function public.hoho_order_register(project_key text,expected_revision integer,source_index integer,vendor_key text,order_quantity numeric,order_unit text,order_memo text default '')
returns uuid language plpgsql security definer set search_path='' as $$
declare m public.hoho_project_materials%rowtype; r jsonb; v text; result uuid; existing public.hoho_project_orders%rowtype;
begin
 if auth.uid() is null or not public.hoho_site_access(project_key) then raise insufficient_privilege; end if;
 if not exists(select 1 from public.hoho_records p where p.category='receptions' and p.parent_id='' and p.record_id=project_key and p.payload->>'status' in ('contract','construct','done') and coalesce(p.payload->>'isDeleted','false')<>'true') then raise exception 'invalid project'; end if;
 if order_quantity is null or not(order_quantity>0 and order_quantity<=1000000) or scale(order_quantity)>3 or char_length(btrim(coalesce(order_unit,''))) not between 1 and 20 or char_length(coalesce(order_memo,''))>1000 then raise exception 'invalid quantity, unit or memo'; end if;
 select * into m from public.hoho_project_materials where project_id=project_key for share;
 if not found or expected_revision is null or expected_revision<>m.revision then raise exception 'material revision conflict'; end if;
 if source_index is null or source_index<0 or source_index>=jsonb_array_length(m.material_rows) then raise exception 'invalid selection'; end if;
 r:=m.material_rows->source_index;
 if btrim(coalesce(r->>'id',''))='' or coalesce(r->>'제품명 / 모델번호','') like 'TEST-%' or r->>'active'='false' or btrim(coalesce(r->>'공간',''))='' or btrim(coalesce(r->>'category',''))='' or btrim(coalesce(r->>'부위',''))='' then raise exception 'invalid selection'; end if;
 if not (m.room_names ? (r->>'공간') or (m.room_names ? '거실·주방' and r->>'공간' in ('거실','주방'))) then raise exception 'invalid room'; end if;
 if exists(select 1 from jsonb_array_elements_text(coalesce(m.excluded_slots,'[]'::jsonb)) e(v) where e.v::jsonb=jsonb_build_array(r->>'공간',r->>'category',r->>'부위')) then raise exception 'excluded selection'; end if;
 select payload->>'vendorName' into v from public.hoho_records where category='receptions' and parent_id='' and record_id=vendor_key and payload->>'isVendor'='true' and payload->>'status'='승인' and coalesce(payload->>'isDeleted','false')<>'true';
 if btrim(coalesce(v,''))='' then raise exception 'invalid vendor'; end if;
 insert into public.hoho_project_orders(project_id,source_revision,product_id,room_name,category,part_name,material,vendor_id,vendor_name,quantity,unit,memo)
 values(project_key,m.revision,r->>'id',r->>'공간',r->>'category',r->>'부위',r,vendor_key,v,order_quantity,btrim(order_unit),coalesce(order_memo,''))
 on conflict(project_id,product_id,room_name,category,part_name) do nothing returning id into result;
 if result is null then
   select * into strict existing from public.hoho_project_orders o where o.project_id=project_key and o.product_id=r->>'id' and o.room_name=r->>'공간' and o.category=r->>'category' and o.part_name=r->>'부위';
   if existing.vendor_id<>vendor_key or existing.quantity<>order_quantity or existing.unit<>btrim(order_unit) or existing.memo<>coalesce(order_memo,'') then raise exception 'order already registered'; end if;
   result:=existing.id;
 end if;
 return result;
end $$;
revoke all on function public.hoho_order_read(text),public.hoho_order_register(text,integer,integer,text,numeric,text,text) from public,anon,authenticated;
grant execute on function public.hoho_order_read(text),public.hoho_order_register(text,integer,integer,text,numeric,text,text) to authenticated;
notify pgrst,'reload schema';