create or replace function public.hoho_expense_page(filter_key text, search_key text, date_key text, from_day date, to_day date, sort_key text, ascending_order boolean, page_no integer, page_size integer)
returns jsonb language sql stable security invoker set search_path='' as $$
with base as materialized (
 select r.*, case date_key when 'planned_date' then r.planned_date when 'registered_at' then (r.registered_at at time zone 'Asia/Seoul')::date else r.expense_date end as day_key
 from public.hoho_expense_read(null) r
 where case filter_key when '전체' then true when '결제완료' then r.paid when '결제지급' then not r.paid and r.accounting_color='gray' when '일용직' then not r.paid and r.accounting_color='blue' when '결제내역' then not r.paid and coalesce(r.accounting_color,'') not in ('gray','blue') else false end
 and (coalesce(search_key,'')='' or position(lower(search_key) in lower(concat_ws(' ',r.contract_no,r.project_name,r.category,r.vendor_name)))>0)
), filtered as materialized (
 select * from base where (from_day is null or day_key>=from_day) and (to_day is null or day_key<=to_day)
), totals as (select count(*) n,coalesce(sum(supply),0) supply,coalesce(sum(supply+(supply+5)/10),0) included from filtered),
ordered as (
 select *, row_number() over(order by
 case when ascending_order and sort_key='supply' then supply end asc nulls last,
 case when not ascending_order and sort_key='supply' then supply end desc nulls last,
 case when ascending_order and sort_key='registered_at' then registered_at end asc nulls last,
 case when not ascending_order and sort_key='registered_at' then registered_at end desc nulls last,
 case when ascending_order then case sort_key when 'planned_date' then planned_date when 'expense_date' then expense_date end end asc nulls last,
 case when not ascending_order then case sort_key when 'planned_date' then planned_date when 'expense_date' then expense_date end end desc nulls last,
 expense_date desc, registered_at desc,id) rn from filtered
), bounds as (select least(greatest(coalesce(page_no,0),0),greatest((n-1)/greatest(1,least(coalesce(page_size,25),100)),0)) p,greatest(1,least(coalesce(page_size,25),100)) sz from totals)
select jsonb_build_object('count',n,'supply',supply,'included',included,'page',p,'rows',coalesce((select jsonb_agg(to_jsonb(o)-'rn'-'day_key' order by rn) from ordered o where rn>p*sz and rn<=(p+1)*sz),'[]'::jsonb)) from totals cross join bounds
$$;
revoke all on function public.hoho_expense_page(text,text,text,date,date,text,boolean,integer,integer) from public,anon;
grant execute on function public.hoho_expense_page(text,text,text,date,date,text,boolean,integer,integer) to authenticated;