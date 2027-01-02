-- NOOK database hardening: public discovery view and foreign-key lookup indexes.
-- Keep the discovery view subject to the caller's RLS policies.
create or replace view public.discover_listings
with (security_invoker = true)
as
select
  p.id,
  p.name,
  p.mode,
  p.category,
  p.address,
  coalesce(d.description, ''::text) as description,
  d.furnished_status,
  d.bedrooms,
  d.bathrooms,
  d.area_sqft,
  d.amenities,
  d.media_urls,
  d.video_urls,
  d.available_from,
  d.security_deposit,
  coalesce((
    select min(u.base_rent)
    from public.units u
    where u.property_id = p.id
      and u.is_active = true
      and u.base_rent > 0::numeric
      and u.unit_type <> 'floor'::text
  ), 0::numeric) as starting_rent,
  owner.display_name as owner_name,
  p.created_at
from public.properties p
join public.profiles owner on owner.id = p.owner_id
left join public.property_listing_details d on d.property_id = p.id
where p.status = 'published'::public.property_status;

-- Add a narrow index for every foreign key that currently lacks a covering
-- leading-column index. Names are deterministic, so this migration is repeatable.
do $$
declare
  fk record;
  idx_name text;
  cols text;
begin
  for fk in
    select c.oid, c.conname, c.conrelid, c.conkey,
           ns.nspname as schema_name, tbl.relname as table_name
    from pg_constraint c
    join pg_class tbl on tbl.oid = c.conrelid
    join pg_namespace ns on ns.oid = tbl.relnamespace
    where c.contype = 'f' and ns.nspname = 'public'
  loop
    if not exists (
      select 1
      from pg_index i
      where i.indrelid = fk.conrelid
        and i.indisvalid
        and i.indpred is null
        and i.indnkeyatts >= cardinality(fk.conkey)
        and (
          select array_agg(i2.attnum order by k.ord)
          from unnest(fk.conkey) with ordinality k(attnum, ord)
          join pg_attribute a2 on a2.attrelid = fk.conrelid and a2.attnum = k.attnum
          join lateral (
            select (i.indkey::smallint[])[k.ord] as attnum
          ) i2 on true
          where i2.attnum = k.attnum
        ) = fk.conkey
    ) then
      select string_agg(quote_ident(a.attname), ', ' order by k.ord)
        into cols
      from unnest(fk.conkey) with ordinality k(attnum, ord)
      join pg_attribute a on a.attrelid = fk.conrelid and a.attnum = k.attnum;
      idx_name := 'nook_fk_' || left(md5(fk.conname), 12);
      execute format('create index if not exists %I on %I.%I (%s)',
        idx_name, fk.schema_name, fk.table_name, cols);
    end if;
  end loop;
end $$;
