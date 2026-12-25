create table public.hoho_trade_catalog (
 id integer primary key check(id=1), revision integer not null default 1,
 groups jsonb not null check(jsonb_typeof(groups)='array'),
 updated_at timestamptz not null default now(), updated_by uuid
);
alter table public.hoho_trade_catalog enable row level security;
revoke all on public.hoho_trade_catalog from public,anon,authenticated;
grant select on public.hoho_trade_catalog to authenticated;
create policy trade_read on public.hoho_trade_catalog for select to authenticated using ((select public.hoho_access()));
insert into public.hoho_trade_catalog(id,groups) values(1,'[{"code":"01","name":"공사준비","aliases":["관리사무소","동의서","보양","양중"],"active":true},{"code":"02","name":"철거","aliases":["철거","일반철거","바닥철거","폐기물"],"active":true},{"code":"03","name":"설비","aliases":["설비","급배수","난방","방수","누수","보일러","가스","배관공사"],"active":true},{"code":"04","name":"전기","aliases":["전기","전기시공","전기자재","조명","통신"],"active":true},{"code":"05","name":"목공","aliases":["목공","목공시공","목자재","몰딩","경량","목수"],"active":true},{"code":"06","name":"창호","aliases":["샷시","샷시자재","샷시시공","샤시"],"active":true},{"code":"07","name":"금속·유리","aliases":["잡철","철물","유리","파티션"],"active":true},{"code":"08","name":"문·문틀","aliases":["문/문틀","문자재","문틀자재","문시공","도어락","방문/문틀"],"active":true},{"code":"09","name":"중문","aliases":["중문","중문자재","중문시공","자동문"],"active":true},{"code":"10","name":"타일","aliases":["타일시공","타일자재","줄눈","주방/현관타일","베란다타일"],"active":true},{"code":"11","name":"욕실","aliases":["도기","수전","욕실장","욕실용품","돔천정","큐비클","거실욕실","안방욕실"],"active":true},{"code":"12","name":"도장","aliases":["도장","도장시공","도장자재","탄성코트"],"active":true},{"code":"13","name":"필름","aliases":["필름","필름시공","필름자재","필름작업"],"active":true},{"code":"14","name":"도배","aliases":["도배","도배시공","도배지","도배부자재"],"active":true},{"code":"15","name":"바닥","aliases":["바닥시공","바닥재","방통"],"active":true},{"code":"16","name":"가구","aliases":["가구","주방가구","일반가구","상판","가구시공","주방가구(현장 미팅 이후 변동될 수 있습니다)"],"active":true},{"code":"17","name":"냉난방·환기","aliases":["시스템에어컨","환기장치"],"active":true},{"code":"18","name":"마무리","aliases":["실리콘","전체청소","준공청소"],"active":true},{"code":"19","name":"기타공사","aliases":["기타","특수공사","기타시공"],"active":true},{"code":"20","name":"현장관리비","aliases":["현장소모품","운반비","주차비","식대"],"active":true},{"code":"21","name":"인건비","aliases":["현장관리 인건비","보조인력","직원"],"active":true},{"code":"22","name":"보험·안전관리비","aliases":["산재보험","고용보험","안전관리비"],"active":true},{"code":"23","name":"AS","aliases":["하자보수","AS자재","AS인건비"],"active":true},{"code":"24","name":"기타경비","aliases":["기타 현장경비"],"active":true}]'::jsonb);
create function public.hoho_trade_save(expected integer, items jsonb) returns integer
language plpgsql security definer set search_path='' as $$
declare old_items jsonb; item jsonb; next_revision integer;
begin
 if auth.uid() is null or not public.hoho_access() or not exists(select 1 from public.hoho_staff where id=auth.uid() and active and staff_role in ('최고관리자','부관리자')) then raise insufficient_privilege; end if;
 if jsonb_typeof(items) is distinct from 'array' or jsonb_array_length(items) not between 1 and 200 then raise exception 'invalid groups'; end if;
 select groups into old_items from public.hoho_trade_catalog where id=1 and revision=expected for update;
 if not found then raise exception 'catalog changed'; end if;
 for item in select value from jsonb_array_elements(items) loop
 if coalesce(item->>'code','') !~ '^[0-9]{2,6}$' or length(trim(coalesce(item->>'name',''))) not between 1 and 100 or jsonb_typeof(item->'aliases') is distinct from 'array' or jsonb_typeof(item->'active') is distinct from 'boolean' then raise exception 'invalid group'; end if;
 if exists(select 1 from jsonb_array_elements(item->'aliases') a where jsonb_typeof(a) <> 'string' or length(trim(a#>>'{}')) not between 1 and 200) then raise exception 'invalid alias'; end if;
 end loop;
 if exists(select 1 from jsonb_array_elements(items) x group by x->>'code' having count(*)>1) or exists(select 1 from jsonb_array_elements(items) x group by x->>'name' having count(*)>1) then raise exception 'duplicate group'; end if;
 if exists(select 1 from jsonb_array_elements(items) x cross join lateral jsonb_array_elements_text(x->'aliases') a group by a having count(*)>1) then raise exception 'duplicate alias'; end if;
 if exists(select 1 from jsonb_array_elements(old_items) o where not exists(select 1 from jsonb_array_elements(items) n where n->>'code'=o->>'code')) then raise exception 'use inactive instead of delete'; end if;
 update public.hoho_trade_catalog set groups=items,revision=revision+1,updated_at=now(),updated_by=auth.uid() where id=1 returning revision into next_revision;
 return next_revision;
end $$;
revoke all on function public.hoho_trade_save(integer,jsonb) from public,anon;
grant execute on function public.hoho_trade_save(integer,jsonb) to authenticated;
