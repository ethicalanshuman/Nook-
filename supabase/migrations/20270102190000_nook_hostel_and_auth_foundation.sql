-- NOOK: production data foundation for Hostel operations and account provisioning.
-- Existing user/property/finance records are preserved. Anonymous table access is removed;
-- authenticated access remains constrained by the RLS policies below.

alter table public.profiles
  add column if not exists workspace_type text;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.profiles'::regclass
      and conname = 'profiles_workspace_type_check'
  ) then
    alter table public.profiles
      add constraint profiles_workspace_type_check
      check (workspace_type is null or workspace_type in ('residential', 'hostel'));
  end if;
end
$$;

create table if not exists public.hostel_settings (
  property_id uuid primary key references public.properties(id) on delete cascade,
  billing_due_day integer not null default 5 check (billing_due_day between 1 and 28),
  electricity_rate numeric(12,4) not null default 0 check (electricity_rate >= 0),
  mess_enabled boolean not null default false,
  mess_billing_mode text not null default 'fixed'
    check (mess_billing_mode in ('fixed', 'usage', 'disabled')),
  notice_board_enabled boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.hostel_beds (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  room_unit_id uuid not null references public.units(id) on delete cascade,
  label text not null,
  status text not null default 'vacant'
    check (status in ('occupied', 'vacant', 'reserved', 'under_maintenance')),
  monthly_fee numeric(12,2) not null default 0 check (monthly_fee >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (room_unit_id, label),
  unique (property_id, id)
);

alter table public.memberships
  add column if not exists bed_id uuid;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.memberships'::regclass
      and conname = 'memberships_property_id_id_key'
  ) then
    alter table public.memberships
      add constraint memberships_property_id_id_key unique (property_id, id);
  end if;

  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.memberships'::regclass
      and conname = 'memberships_hostel_bed_property_fk'
  ) then
    alter table public.memberships
      add constraint memberships_hostel_bed_property_fk
      foreign key (property_id, bed_id)
      references public.hostel_beds(property_id, id)
      on delete set null (bed_id);
  end if;
end
$$;

create table if not exists public.hostel_mess_plans (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  name text not null,
  description text not null default '',
  monthly_amount numeric(12,2) not null default 0 check (monthly_amount >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (property_id, id)
);

create table if not exists public.hostel_meal_plan_assignments (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null,
  membership_id uuid not null,
  plan_id uuid not null,
  start_date date not null,
  end_date date,
  status text not null default 'active'
    check (status in ('active', 'paused', 'ended')),
  created_at timestamptz not null default now(),
  constraint hostel_meal_assignment_membership_fk
    foreign key (property_id, membership_id)
    references public.memberships(property_id, id) on delete cascade,
  constraint hostel_meal_assignment_plan_fk
    foreign key (property_id, plan_id)
    references public.hostel_mess_plans(property_id, id),
  check (end_date is null or end_date >= start_date)
);

create table if not exists public.bill_line_items (
  id uuid primary key default gen_random_uuid(),
  bill_id uuid not null references public.bills(id) on delete cascade,
  category text not null
    check (category in ('rent', 'electricity', 'mess', 'maintenance', 'other', 'credit')),
  label text not null,
  quantity numeric(12,3) not null default 1 check (quantity > 0),
  unit_price numeric(12,2) not null default 0 check (unit_price >= 0),
  amount numeric(12,2) not null check (amount >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.property_staff (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  account_user_id uuid references public.profiles(id) on delete set null,
  display_name text not null,
  phone text,
  email text,
  job_title text not null,
  status text not null default 'active'
    check (status in ('invited', 'active', 'suspended', 'ended')),
  permissions jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.hostel_notices (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  created_by uuid not null references public.profiles(id),
  title text not null,
  body text not null,
  audience text not null default 'residents'
    check (audience in ('residents', 'staff', 'everyone')),
  status text not null default 'published'
    check (status in ('draft', 'published', 'archived')),
  visible_from timestamptz not null default now(),
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (expires_at is null or expires_at > visible_from)
);

create index if not exists hostel_beds_room_idx
  on public.hostel_beds(property_id, room_unit_id, status);
create index if not exists hostel_beds_property_status_idx
  on public.hostel_beds(property_id, status);
create index if not exists memberships_bed_idx
  on public.memberships(bed_id) where bed_id is not null;
create index if not exists hostel_mess_plans_property_idx
  on public.hostel_mess_plans(property_id, is_active);
create index if not exists hostel_meal_assignments_membership_idx
  on public.hostel_meal_plan_assignments(membership_id, status);
create index if not exists bill_line_items_bill_idx
  on public.bill_line_items(bill_id);
create index if not exists property_staff_property_idx
  on public.property_staff(property_id, status);
create index if not exists hostel_notices_property_visible_idx
  on public.hostel_notices(property_id, status, visible_from desc);

alter table public.hostel_settings enable row level security;
alter table public.hostel_beds enable row level security;
alter table public.hostel_mess_plans enable row level security;
alter table public.hostel_meal_plan_assignments enable row level security;
alter table public.bill_line_items enable row level security;
alter table public.property_staff enable row level security;
alter table public.hostel_notices enable row level security;

drop policy if exists hostel_settings_select_related on public.hostel_settings;
create policy hostel_settings_select_related on public.hostel_settings
for select to authenticated
using (public.nook_owns_property(property_id) or public.nook_is_property_member(property_id));

drop policy if exists hostel_settings_owner_insert on public.hostel_settings;
create policy hostel_settings_owner_insert on public.hostel_settings
for insert to authenticated with check (public.nook_owns_property(property_id));
drop policy if exists hostel_settings_owner_update on public.hostel_settings;
create policy hostel_settings_owner_update on public.hostel_settings
for update to authenticated using (public.nook_owns_property(property_id))
with check (public.nook_owns_property(property_id));
drop policy if exists hostel_settings_owner_delete on public.hostel_settings;
create policy hostel_settings_owner_delete on public.hostel_settings
for delete to authenticated using (public.nook_owns_property(property_id));

drop policy if exists hostel_beds_select_related on public.hostel_beds;
create policy hostel_beds_select_related on public.hostel_beds
for select to authenticated
using (
  public.nook_owns_property(property_id)
  or exists (
    select 1 from public.memberships m
    where m.property_id = hostel_beds.property_id
      and m.bed_id = hostel_beds.id
      and m.user_id = (select auth.uid())
      and m.status = 'active'::public.membership_status
  )
);

drop policy if exists hostel_beds_owner_insert on public.hostel_beds;
create policy hostel_beds_owner_insert on public.hostel_beds
for insert to authenticated with check (public.nook_owns_property(property_id));
drop policy if exists hostel_beds_owner_update on public.hostel_beds;
create policy hostel_beds_owner_update on public.hostel_beds
for update to authenticated using (public.nook_owns_property(property_id))
with check (public.nook_owns_property(property_id));
drop policy if exists hostel_beds_owner_delete on public.hostel_beds;
create policy hostel_beds_owner_delete on public.hostel_beds
for delete to authenticated using (public.nook_owns_property(property_id));

drop policy if exists hostel_mess_plans_select_related on public.hostel_mess_plans;
create policy hostel_mess_plans_select_related on public.hostel_mess_plans
for select to authenticated
using (public.nook_owns_property(property_id) or public.nook_is_property_member(property_id));

drop policy if exists hostel_mess_plans_owner_insert on public.hostel_mess_plans;
create policy hostel_mess_plans_owner_insert on public.hostel_mess_plans
for insert to authenticated with check (public.nook_owns_property(property_id));
drop policy if exists hostel_mess_plans_owner_update on public.hostel_mess_plans;
create policy hostel_mess_plans_owner_update on public.hostel_mess_plans
for update to authenticated using (public.nook_owns_property(property_id))
with check (public.nook_owns_property(property_id));
drop policy if exists hostel_mess_plans_owner_delete on public.hostel_mess_plans;
create policy hostel_mess_plans_owner_delete on public.hostel_mess_plans
for delete to authenticated using (public.nook_owns_property(property_id));

drop policy if exists hostel_meal_assignments_select_related on public.hostel_meal_plan_assignments;
create policy hostel_meal_assignments_select_related on public.hostel_meal_plan_assignments
for select to authenticated
using (
  exists (
    select 1 from public.memberships m
    where m.id = hostel_meal_plan_assignments.membership_id
      and m.property_id = hostel_meal_plan_assignments.property_id
      and (m.user_id = (select auth.uid()) or public.nook_owns_property(m.property_id))
  )
);

drop policy if exists hostel_meal_assignments_owner_insert on public.hostel_meal_plan_assignments;
create policy hostel_meal_assignments_owner_insert on public.hostel_meal_plan_assignments
for insert to authenticated with check (public.nook_owns_property(property_id));
drop policy if exists hostel_meal_assignments_owner_update on public.hostel_meal_plan_assignments;
create policy hostel_meal_assignments_owner_update on public.hostel_meal_plan_assignments
for update to authenticated using (public.nook_owns_property(property_id))
with check (public.nook_owns_property(property_id));
drop policy if exists hostel_meal_assignments_owner_delete on public.hostel_meal_plan_assignments;
create policy hostel_meal_assignments_owner_delete on public.hostel_meal_plan_assignments
for delete to authenticated using (public.nook_owns_property(property_id));

drop policy if exists bill_line_items_select_related on public.bill_line_items;
create policy bill_line_items_select_related on public.bill_line_items
for select to authenticated
using (
  exists (
    select 1
    from public.bills b
    join public.memberships m on m.id = b.membership_id
    where b.id = bill_line_items.bill_id
      and (m.user_id = (select auth.uid()) or public.nook_owns_property(m.property_id))
  )
);

drop policy if exists bill_line_items_owner_insert on public.bill_line_items;
create policy bill_line_items_owner_insert on public.bill_line_items
for insert to authenticated with check (
  exists (select 1 from public.bills b
    join public.memberships m on m.id = b.membership_id
    where b.id = bill_line_items.bill_id and public.nook_owns_property(m.property_id))
);
drop policy if exists bill_line_items_owner_update on public.bill_line_items;
create policy bill_line_items_owner_update on public.bill_line_items
for update to authenticated using (
  exists (select 1 from public.bills b
    join public.memberships m on m.id = b.membership_id
    where b.id = bill_line_items.bill_id and public.nook_owns_property(m.property_id))
) with check (
  exists (select 1 from public.bills b
    join public.memberships m on m.id = b.membership_id
    where b.id = bill_line_items.bill_id and public.nook_owns_property(m.property_id))
);
drop policy if exists bill_line_items_owner_delete on public.bill_line_items;
create policy bill_line_items_owner_delete on public.bill_line_items
for delete to authenticated using (
  exists (select 1 from public.bills b
    join public.memberships m on m.id = b.membership_id
    where b.id = bill_line_items.bill_id and public.nook_owns_property(m.property_id))
);

drop policy if exists property_staff_select_related on public.property_staff;
create policy property_staff_select_related on public.property_staff
for select to authenticated
using (public.nook_owns_property(property_id) or account_user_id = (select auth.uid()));

drop policy if exists property_staff_owner_insert on public.property_staff;
create policy property_staff_owner_insert on public.property_staff
for insert to authenticated with check (public.nook_owns_property(property_id));
drop policy if exists property_staff_owner_update on public.property_staff;
create policy property_staff_owner_update on public.property_staff
for update to authenticated using (public.nook_owns_property(property_id))
with check (public.nook_owns_property(property_id));
drop policy if exists property_staff_owner_delete on public.property_staff;
create policy property_staff_owner_delete on public.property_staff
for delete to authenticated using (public.nook_owns_property(property_id));

drop policy if exists hostel_notices_select_related on public.hostel_notices;
create policy hostel_notices_select_related on public.hostel_notices
for select to authenticated
using (
  public.nook_owns_property(property_id)
  or (
    public.nook_is_property_member(property_id)
    and audience in ('residents', 'everyone')
    and status = 'published'
    and visible_from <= now()
    and (expires_at is null or expires_at > now())
  )
  or exists (
    select 1 from public.property_staff ps
    where ps.property_id = hostel_notices.property_id
      and ps.account_user_id = (select auth.uid())
      and ps.status = 'active'
      and hostel_notices.audience in ('staff', 'everyone')
      and hostel_notices.status = 'published'
  )
);

drop policy if exists hostel_notices_owner_insert on public.hostel_notices;
create policy hostel_notices_owner_insert on public.hostel_notices
for insert to authenticated
with check (created_by = (select auth.uid()) and public.nook_owns_property(property_id));
drop policy if exists hostel_notices_owner_update on public.hostel_notices;
create policy hostel_notices_owner_update on public.hostel_notices
for update to authenticated
using (public.nook_owns_property(property_id))
with check (created_by = (select auth.uid()) and public.nook_owns_property(property_id));
drop policy if exists hostel_notices_owner_delete on public.hostel_notices;
create policy hostel_notices_owner_delete on public.hostel_notices
for delete to authenticated using (public.nook_owns_property(property_id));

-- Tighten Data API privileges. RLS remains the row-level authorization boundary.
revoke all on table
  public.profiles, public.user_roles, public.properties, public.units,
  public.memberships, public.meter_readings, public.bills,
  public.payment_submissions, public.maintenance_requests, public.audit_events
from anon;

grant select, insert, update on table public.profiles to authenticated;
grant select on table public.user_roles to authenticated;
grant select, insert, update, delete on table public.properties to authenticated;
grant select, insert, update, delete on table public.units to authenticated;
grant select, insert, update, delete on table public.memberships to authenticated;
grant select, insert, delete on table public.meter_readings to authenticated;
grant select, insert, update on table public.bills to authenticated;
grant select, insert, update on table public.payment_submissions to authenticated;
grant select, insert, update on table public.maintenance_requests to authenticated;
grant select, insert on table public.audit_events to authenticated;

revoke all on table
  public.hostel_settings, public.hostel_beds, public.hostel_mess_plans,
  public.hostel_meal_plan_assignments, public.bill_line_items,
  public.property_staff, public.hostel_notices
from anon;

grant select, insert, update, delete on table
  public.hostel_settings, public.hostel_beds, public.hostel_mess_plans,
  public.hostel_meal_plan_assignments, public.bill_line_items,
  public.property_staff, public.hostel_notices
to authenticated;

-- Create the minimal user profile and self-selected non-privileged role after Auth sign-up.
-- The only roles that may be self-selected are owner and tenant; admin/staff/provider grants
-- must be performed by trusted server-side administration.
create or replace function public.handle_nook_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_role text;
  v_workspace text;
begin
  v_role := lower(coalesce(new.raw_user_meta_data ->> 'role', 'tenant'));
  if v_role not in ('owner', 'tenant') then
    v_role := 'tenant';
  end if;

  v_workspace := case
    when v_role = 'owner' and lower(coalesce(new.raw_user_meta_data ->> 'workspace_type', 'residential')) = 'hostel'
      then 'hostel'
    when v_role = 'owner' then 'residential'
    else null
  end;

  insert into public.profiles (id, display_name, phone, email, workspace_type)
  values (
    new.id,
    coalesce(
      nullif(new.raw_user_meta_data ->> 'display_name', ''),
      nullif(split_part(coalesce(new.email, new.phone, ''), '@', 1), ''),
      'NOOK User'
    ),
    nullif(new.raw_user_meta_data ->> 'phone', ''),
    new.email,
    v_workspace
  )
  on conflict (id) do nothing;

  insert into public.user_roles (user_id, role)
  values (new.id, v_role::public.nook_role)
  on conflict (user_id, role) do nothing;

  return new;
end;
$$;

revoke all on function public.handle_nook_new_user() from public, anon, authenticated;
drop trigger if exists on_nook_auth_user_created on auth.users;
create trigger on_nook_auth_user_created
after insert on auth.users
for each row execute function public.handle_nook_new_user();
