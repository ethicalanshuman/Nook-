-- NOOK core relational schema (PostgreSQL / Supabase compatible)
-- Apply only after provisioning a project and reviewing the security checklist.
create extension if not exists pgcrypto;

create type public.nook_role as enum ('owner','tenant','staff','admin','service_provider');
create type public.property_mode as enum ('normal_rental','hostel_pg');
create type public.property_status as enum ('draft','pending_review','published','rejected','suspended');
create type public.membership_status as enum ('invited','pending','active','suspended','ended');
create type public.bill_status as enum ('draft','issued','partially_paid','paid','overdue','void');
create type public.payment_status as enum ('submitted','verified','rejected','refunded');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  phone text,
  email text,
  preferred_language text not null default 'en',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.user_roles (
  user_id uuid not null references public.profiles(id) on delete cascade,
  role public.nook_role not null,
  granted_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  primary key (user_id, role)
);

create table public.properties (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id),
  name text not null,
  mode public.property_mode not null,
  category text not null,
  address jsonb not null default '{}'::jsonb,
  building_code_hash text,
  status public.property_status not null default 'draft',
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.units (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  parent_unit_id uuid references public.units(id) on delete cascade,
  label text not null,
  unit_type text not null,
  capacity integer not null default 1 check (capacity > 0),
  base_rent numeric(12,2) not null default 0 check (base_rent >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique(property_id, parent_unit_id, label)
);

create table public.memberships (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  unit_id uuid references public.units(id),
  user_id uuid not null references public.profiles(id),
  status public.membership_status not null default 'pending',
  start_date date,
  end_date date,
  rent_amount numeric(12,2) not null default 0 check (rent_amount >= 0),
  security_deposit numeric(12,2) not null default 0 check (security_deposit >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.meter_readings (
  id uuid primary key default gen_random_uuid(),
  membership_id uuid not null references public.memberships(id) on delete cascade,
  reading_value numeric(14,3) not null check (reading_value >= 0),
  reading_at timestamptz not null default now(),
  recorded_by uuid not null references public.profiles(id),
  evidence_path text,
  created_at timestamptz not null default now()
);

create table public.bills (
  id uuid primary key default gen_random_uuid(),
  membership_id uuid not null references public.memberships(id),
  period_start date not null,
  period_end date not null,
  rent_amount numeric(12,2) not null default 0 check (rent_amount >= 0),
  utility_amount numeric(12,2) not null default 0 check (utility_amount >= 0),
  fees_amount numeric(12,2) not null default 0 check (fees_amount >= 0),
  credits_amount numeric(12,2) not null default 0 check (credits_amount >= 0),
  total_amount numeric(12,2) generated always as (rent_amount + utility_amount + fees_amount - credits_amount) stored,
  status public.bill_status not null default 'draft',
  due_date date not null,
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now(),
  unique(membership_id, period_start, period_end),
  check (period_end >= period_start)
);

create table public.payment_submissions (
  id uuid primary key default gen_random_uuid(),
  bill_id uuid not null references public.bills(id),
  tenant_id uuid not null references public.profiles(id),
  amount numeric(12,2) not null check (amount > 0),
  method text not null default 'manual',
  reference text,
  evidence_path text,
  status public.payment_status not null default 'submitted',
  reviewed_by uuid references public.profiles(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.maintenance_requests (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id),
  unit_id uuid references public.units(id),
  raised_by uuid not null references public.profiles(id),
  title text not null,
  description text not null,
  priority text not null default 'normal',
  status text not null default 'open',
  assigned_to uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.audit_events (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id),
  property_id uuid references public.properties(id),
  action text not null,
  entity_type text not null,
  entity_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index properties_owner_idx on public.properties(owner_id);
create index units_property_idx on public.units(property_id);
create index memberships_user_idx on public.memberships(user_id);
create index memberships_property_idx on public.memberships(property_id);
create index bills_membership_due_idx on public.bills(membership_id, due_date);
create index payment_submissions_bill_idx on public.payment_submissions(bill_id, created_at desc);
create index maintenance_property_status_idx on public.maintenance_requests(property_id, status);

-- RLS is enabled by default for every user-facing table.
alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.properties enable row level security;
alter table public.units enable row level security;
alter table public.memberships enable row level security;
alter table public.meter_readings enable row level security;
alter table public.bills enable row level security;
alter table public.payment_submissions enable row level security;
alter table public.maintenance_requests enable row level security;
alter table public.audit_events enable row level security;

-- Deliberately no permissive policies here. Policies must be added only after
-- helper functions for verified role/property membership are reviewed and tested.
-- Never expose service-role keys in Flutter. All privileged actions must run server-side.
