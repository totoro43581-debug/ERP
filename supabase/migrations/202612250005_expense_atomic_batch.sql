create or replace function public.hoho_expense_save_batch(project_key text, entries jsonb, dates jsonb)
returns void language plpgsql security invoker set search_path='' as $$
declare a jsonb;
begin
 if auth.uid() is null or not public.hoho_access() then raise insufficient_privilege; end if;
 if jsonb_typeof(entries) is distinct from 'array' or jsonb_typeof(dates) is distinct from 'array' then raise exception 'invalid batch'; end if;
 if jsonb_array_length(entries)+jsonb_array_length(dates) not between 1 and 500 then raise exception 'invalid batch size'; end if;
 if jsonb_array_length(entries)>0 then perform public.hoho_expense_save(project_key,entries); end if;
 for a in select * from jsonb_array_elements(dates) order by value->>'id' loop
  perform public.hoho_expense_confirm_date(project_key,(a->>'id')::uuid,(a->>'date')::date);
 end loop;
end $$;
revoke all on function public.hoho_expense_save_batch(text,jsonb,jsonb) from public,anon;
grant execute on function public.hoho_expense_save_batch(text,jsonb,jsonb) to authenticated;