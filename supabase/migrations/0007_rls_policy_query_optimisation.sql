-- NOOK RLS query planning improvements.
-- Wrap direct auth.uid() calls in scalar SELECTs so Postgres can evaluate them
-- once per statement rather than once per candidate row.
do $$
declare
  p record;
  using_sql text;
  check_sql text;
  stmt text;
begin
  for p in
    select schemaname, tablename, policyname, qual, with_check
    from pg_policies
    where schemaname = 'public'
      and (coalesce(qual, '') like '%auth.uid()%'
        or coalesce(with_check, '') like '%auth.uid()%')
  loop
    using_sql := case when p.qual is null then null
      else replace(p.qual, 'auth.uid()', '(select auth.uid())') end;
    check_sql := case when p.with_check is null then null
      else replace(p.with_check, 'auth.uid()', '(select auth.uid())') end;
    stmt := format('alter policy %I on %I.%I', p.policyname, p.schemaname, p.tablename);
    if using_sql is not null then stmt := stmt || format(' using (%s)', using_sql); end if;
    if check_sql is not null then stmt := stmt || format(' with check (%s)', check_sql); end if;
    execute stmt;
  end loop;
end $$;

create index if not exists nook_fk_property_enquiries_requester
  on public.property_enquiries(requester_id);
create index if not exists nook_fk_saved_properties_property
  on public.saved_properties(property_id);
create index if not exists nook_fk_units_parent_unit
  on public.units(parent_unit_id);
