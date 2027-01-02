-- Move database authorization helpers out of the exposed public API schema.
-- RLS policies continue to call these functions by OID after ALTER FUNCTION SET SCHEMA.
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated, service_role;

alter function public.nook_is_admin() set schema private;
alter function public.nook_owns_property(uuid) set schema private;
alter function public.nook_is_property_member(uuid) set schema private;
alter function public.nook_can_access_membership(uuid) set schema private;

create or replace function private.nook_is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.user_roles
    where user_id = (select auth.uid())
      and role = 'admin'::public.nook_role
  );
$$;

create or replace function private.nook_owns_property(p_property_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.properties
    where id = p_property_id
      and owner_id = (select auth.uid())
  ) or private.nook_is_admin();
$$;

create or replace function private.nook_is_property_member(p_property_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.memberships
    where property_id = p_property_id
      and user_id = (select auth.uid())
      and status = 'active'::public.membership_status
  );
$$;

create or replace function private.nook_can_access_membership(p_membership_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.memberships m
    where m.id = p_membership_id
      and (
        m.user_id = (select auth.uid())
        or private.nook_owns_property(m.property_id)
      )
  );
$$;

revoke all on function private.nook_is_admin() from public, anon;
revoke all on function private.nook_owns_property(uuid) from public, anon;
revoke all on function private.nook_is_property_member(uuid) from public, anon;
revoke all on function private.nook_can_access_membership(uuid) from public, anon;

grant execute on function private.nook_is_admin() to authenticated, service_role;
grant execute on function private.nook_owns_property(uuid) to authenticated, service_role;
grant execute on function private.nook_is_property_member(uuid) to authenticated, service_role;
grant execute on function private.nook_can_access_membership(uuid) to authenticated, service_role;
