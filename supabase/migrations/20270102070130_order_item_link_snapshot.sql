-- Keep historical orders unchanged. New registrations persist source metadata.
alter table public.hoho_project_orders
 add column catalog_revision integer,
 add column source_estimate_id text,
 add column estimate_item_code text,
 add column estimate_item_group text,
 add column estimate_item_name text,
 add column trade_code text,
 add column trade_name text,
 add column vendor_category text;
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
 return source||jsonb_build_object('vendors',vendors,'orders',orders,'estimate_lines',lines,'trade_catalog',catalog,'source_estimate_id',case when e is not null then est_id else '' end);
end $$;

create or replace function public.hoho_order_register_linked(project_key text,expected_revision integer,source_index integer,vendor_key text,order_quantity numeric,order_unit text,order_memo text,expected_catalog_revision integer,expected_estimate_id text,estimate_code text,estimate_group text)
returns uuid language plpgsql security definer set search_path='' as $$
declare m public.hoho_project_materials%rowtype; r jsonb; v text; result uuid; existing public.hoho_project_orders%rowtype;
 c public.hoho_trade_catalog%rowtype; src jsonb; line jsonb; rule jsonb; g jsonb; vp jsonb; linked jsonb; cat text; trade text; trade_label text; vendor_cat text; source_estimate text;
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
 -- Read current master data and lock its revision until this registration commits.
 select * into c from public.hoho_trade_catalog where id=1 for share;
 if not found or expected_catalog_revision is distinct from c.revision then raise exception 'catalog revision conflict'; end if;
 src:=public.hoho_order_read(project_key);
 source_estimate:=coalesce(src->>'source_estimate_id','');
 if expected_estimate_id is distinct from source_estimate then raise exception 'estimate source conflict'; end if;
 select payload into vp from public.hoho_records where category='receptions' and parent_id='' and record_id=vendor_key and payload->>'isVendor'='true' and payload->>'status'='승인' and coalesce(payload->>'isDeleted','false')<>'true' for share;
 v:=vp->>'vendorName';
 if btrim(coalesce(v,''))='' then raise exception 'invalid vendor'; end if;
 vendor_cat:=vp->>'category';
 if btrim(coalesce(estimate_code,''))<>'' then
   select value into line from jsonb_array_elements(src->'estimate_lines') where value->>'code'=estimate_code and value->>'group'=estimate_group limit 1;
   if line is null then raise exception 'invalid estimate item'; end if;
   rule:=coalesce(c.item_rules->estimate_code,'{}'::jsonb);
   select value into g from jsonb_array_elements(c.groups)
     where value->>'active'='true' and
       (case when rule ? 'tradeCode' then value->>'code'=rule->>'tradeCode'
         else value->>'name'=estimate_group or (value->'aliases') ? estimate_group end)
     limit 1;
   if g is null then raise exception 'invalid item trade'; end if;
   trade:=g->>'code'; trade_label:=g->>'name';
   select a.value into vendor_cat from jsonb_array_elements_text(g->'aliases') with ordinality a(value,ord)
     where public.hoho_vendor_categories(vp) ? a.value order by a.ord desc limit 1;
   if vendor_cat is null then raise exception 'ineligible vendor'; end if;
   if jsonb_typeof(vp->'estimateItemCodes')='array' and jsonb_array_length(vp->'estimateItemCodes')>0 and not (vp->'estimateItemCodes' ? estimate_code) then raise exception 'ineligible vendor'; end if;
   linked:=case when jsonb_typeof(rule->'vendorIds')='array' then rule->'vendorIds'
     when rule->>'vendorLinked'='true' and btrim(coalesce(rule->>'workVendorId',''))<>'' then jsonb_build_array(rule->>'workVendorId') else '[]'::jsonb end;
   if jsonb_array_length(linked)>0 and not (linked ? vendor_key) then raise exception 'ineligible vendor'; end if;
   cat:=case when r->>'category' in ('주방','주방가구','신발장','붙박이장') then '가구' else r->>'category' end;
   if jsonb_typeof(vp->'materialCapabilities')='array' and jsonb_array_length(vp->'materialCapabilities')>0 and not exists(
     select 1 from jsonb_array_elements(vp->'materialCapabilities') e
     where e->>'category'=cat and e->>'part' in ('',r->>'부위')) then raise exception 'ineligible vendor'; end if;
   -- Enforce explicit material rules. Automatic inference stays in the Dart analyzer.
   if rule->>'mode'='none' then raise exception 'invalid estimate item'; end if;
   if rule->>'mode'='fixed' and not (coalesce(rule->'rooms','[]'::jsonb) ? (r->>'공간')) then raise exception 'invalid estimate scope'; end if;
   if rule->>'mode' in ('fixed','choose') and not exists(
     select 1 from jsonb_array_elements(case when jsonb_typeof(rule->'materials')='array' then rule->'materials' else jsonb_build_array(jsonb_build_object('category',rule->>'category','part',rule->>'part')) end) e
     where (case when e->>'category' in ('주방','주방가구','신발장','붙박이장') then '가구' else e->>'category' end)=cat and e->>'part'=r->>'부위')
     then raise exception 'invalid estimate scope'; end if;
 elsif btrim(coalesce(estimate_group,''))<>'' then raise exception 'invalid estimate item';
 end if;
 insert into public.hoho_project_orders(project_id,source_revision,product_id,room_name,category,part_name,material,vendor_id,vendor_name,quantity,unit,memo,catalog_revision,source_estimate_id,estimate_item_code,estimate_item_group,estimate_item_name,trade_code,trade_name,vendor_category)
 values(project_key,m.revision,r->>'id',r->>'공간',r->>'category',r->>'부위',r,vendor_key,v,order_quantity,btrim(order_unit),coalesce(order_memo,''),c.revision,nullif(source_estimate,''),line->>'code',line->>'group',line->>'name',trade,trade_label,vendor_cat)
 on conflict(project_id,product_id,room_name,category,part_name) do nothing returning id into result;
 if result is null then
   select * into strict existing from public.hoho_project_orders o where o.project_id=project_key and o.product_id=r->>'id' and o.room_name=r->>'공간' and o.category=r->>'category' and o.part_name=r->>'부위';
   if existing.vendor_id<>vendor_key or existing.quantity<>order_quantity or existing.unit<>btrim(order_unit) or existing.memo<>coalesce(order_memo,'') or existing.estimate_item_code is distinct from (line->>'code') or existing.estimate_item_group is distinct from (line->>'group') or existing.source_estimate_id is distinct from nullif(source_estimate,'') or existing.trade_code is distinct from trade or existing.vendor_category is distinct from vendor_cat then raise exception 'order already registered'; end if;
   result:=existing.id;
 end if;
 return result;
end $$;

revoke all on function public.hoho_order_register_linked(text,integer,integer,text,numeric,text,text,integer,text,text,text) from public,anon,authenticated;
grant execute on function public.hoho_order_register_linked(text,integer,integer,text,numeric,text,text,integer,text,text,text) to authenticated;
notify pgrst,'reload schema';
