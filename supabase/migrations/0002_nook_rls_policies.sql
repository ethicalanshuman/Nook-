-- NOOK row-level security policies.
-- Apply after 0001_nook_core_schema.sql. No client can grant roles or approve its own payments.
create or replace function public.nook_is_admin()
returns boolean language sql stable security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = auth.uid() and role = 'admin'::public.nook_role
  );
$$;

create or replace function public.nook_owns_property(p_property_id uuid)
returns boolean language sql stable security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.properties
    where id = p_property_id and owner_id = auth.uid()
  ) or public.nook_is_admin();
$$;

create or replace function public.nook_is_property_member(p_property_id uuid)
returns boolean language sql stable security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.memberships
    where property_id = p_property_id
      and user_id = auth.uid()
      and status = 'active'::public.membership_status
  );
$$;

create or replace function public.nook_can_access_membership(p_membership_id uuid)
returns boolean language sql stable security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.memberships m
    where m.id = p_membership_id
      and (m.user_id = auth.uid() or public.nook_owns_property(m.property_id))
  );
$$;

revoke all on function public.nook_is_admin() from public;
revoke all on function public.nook_owns_property(uuid) from public;
revoke all on function public.nook_is_property_member(uuid) from public;
revoke all on function public.nook_can_access_membership(uuid) from public;
grant execute on function public.nook_is_admin() to authenticated;
grant execute on function public.nook_owns_property(uuid) to authenticated;
grant execute on function public.nook_is_property_member(uuid) to authenticated;
grant execute on function public.nook_can_access_membership(uuid) to authenticated;

-- Profiles: users may read and update only their own profile.
create policy profiles_select_self on public.profiles
for select to authenticated using (id = auth.uid() or public.nook_is_admin());
create policy profiles_insert_self on public.profiles
for insert to authenticated with check (id = auth.uid());
create policy profiles_update_self on public.profiles
for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- Role grants are never client-writable.
create policy user_roles_select_self on public.user_roles
for select to authenticated using (user_id = auth.uid() or public.nook_is_admin());

-- Owners manage their properties; public discovery is limited to published listings.
create policy properties_select_visible on public.properties
for select to authenticated
using (owner_id = auth.uid() or status = 'published'::public.property_status
  or public.nook_is_property_member(id) or public.nook_is_admin());
create policy properties_insert_owner on public.properties
for insert to authenticated
with check (owner_id = auth.uid()
  and exists (select 1 from public.user_roles r
    where r.user_id = auth.uid() and r.role = 'owner'::public.nook_role));
create policy properties_update_owner on public.properties
for update to authenticated using (public.nook_owns_property(id))
with check (public.nook_owns_property(id));
create policy properties_delete_owner on public.properties
for delete to authenticated using (public.nook_owns_property(id));

-- Units are visible to owners, active residents, and seekers viewing published listings.
create policy units_select_visible on public.units
for select to authenticated using (
  public.nook_owns_property(property_id)
  or public.nook_is_property_member(property_id)
  or exists (select 1 from public.properties p
    where p.id = property_id and p.status = 'published'::public.property_status)
);
create policy units_owner_write on public.units
for all to authenticated
using (public.nook_owns_property(property_id))
with check (public.nook_owns_property(property_id));

-- Membership records are visible only to the tenant, property owner, or admin.
create policy memberships_select_related on public.memberships
for select to authenticated
using (user_id = auth.uid() or public.nook_owns_property(property_id));
create policy memberships_owner_insert on public.memberships
for insert to authenticated
with check (public.nook_owns_property(property_id));
create policy memberships_owner_update on public.memberships
for update to authenticated
using (public.nook_owns_property(property_id))
with check (public.nook_owns_property(property_id));
create policy memberships_owner_delete on public.memberships
for delete to authenticated
using (public.nook_owns_property(property_id));

create policy meter_readings_select_related on public.meter_readings
for select to authenticated using (public.nook_can_access_membership(membership_id));
create policy meter_readings_owner_insert on public.meter_readings
for insert to authenticated
with check (recorded_by = auth.uid() and exists (
  select 1 from public.memberships m
  where m.id = membership_id and public.nook_owns_property(m.property_id)
));
create policy meter_readings_owner_delete on public.meter_readings
for delete to authenticated
using (exists (select 1 from public.memberships m
  where m.id = membership_id and public.nook_owns_property(m.property_id)));

create policy bills_select_related on public.bills
for select to authenticated using (public.nook_can_access_membership(membership_id));
create policy bills_owner_insert on public.bills
for insert to authenticated
with check (created_by = auth.uid() and exists (
  select 1 from public.memberships m
  where m.id = membership_id and public.nook_owns_property(m.property_id)
));
create policy bills_owner_update on public.bills
for update to authenticated
using (exists (select 1 from public.memberships m
  where m.id = membership_id and public.nook_owns_property(m.property_id)))
with check (exists (select 1 from public.memberships m
  where m.id = membership_id and public.nook_owns_property(m.property_id)));

-- Tenants submit payment evidence; only the owner/admin can review or alter its status.
create policy payments_select_related on public.payment_submissions
for select to authenticated
using (tenant_id = auth.uid() or exists (
  select 1 from public.bills b join public.memberships m on m.id = b.membership_id
  where b.id = bill_id and public.nook_owns_property(m.property_id)
));
create policy payments_tenant_insert on public.payment_submissions
for insert to authenticated
with check (tenant_id = auth.uid() and status = 'submitted'::public.payment_status
  and reviewed_by is null and reviewed_at is null
  and exists (select 1 from public.bills b
    join public.memberships m on m.id = b.membership_id
    where b.id = bill_id and m.user_id = auth.uid()));
create policy payments_owner_review on public.payment_submissions
for update to authenticated
using (exists (select 1 from public.bills b
  join public.memberships m on m.id = b.membership_id
  where b.id = bill_id and public.nook_owns_property(m.property_id)))
with check (exists (select 1 from public.bills b
  join public.memberships m on m.id = b.membership_id
  where b.id = bill_id and public.nook_owns_property(m.property_id)));

create policy maintenance_select_related on public.maintenance_requests
for select to authenticated
using (raised_by = auth.uid() or public.nook_owns_property(property_id));
create policy maintenance_member_insert on public.maintenance_requests
for insert to authenticated
with check (raised_by = auth.uid() and public.nook_is_property_member(property_id));
create policy maintenance_owner_update on public.maintenance_requests
for update to authenticated using (public.nook_owns_property(property_id))
with check (public.nook_owns_property(property_id));

create policy audit_select_owner on public.audit_events
for select to authenticated
using (property_id is not null and public.nook_owns_property(property_id));
create policy audit_insert_owner on public.audit_events
for insert to authenticated
with check (actor_id = auth.uid()
  and (property_id is null or public.nook_owns_property(property_id)));

-- No anonymous access is granted. No client-side policy can grant admin or service-provider roles.
