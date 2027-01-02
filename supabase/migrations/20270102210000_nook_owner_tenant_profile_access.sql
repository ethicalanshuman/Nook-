-- Allow owners to read only profile data belonging to tenants linked to their own properties.
drop policy if exists profiles_select_property_owner on public.profiles;
create policy profiles_select_property_owner
on public.profiles
for select to authenticated
using (
  exists (
    select 1
    from public.memberships m
    where m.user_id = profiles.id
      and private.nook_owns_property(m.property_id)
  )
);

-- Owners may see tenant profiles linked to pending join requests as well.
drop policy if exists profiles_select_join_request_owner on public.profiles;
create policy profiles_select_join_request_owner
on public.profiles
for select to authenticated
using (
  exists (
    select 1
    from public.property_join_requests jr
    where jr.tenant_id = profiles.id
      and private.nook_owns_property(jr.property_id)
  )
);
