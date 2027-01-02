-- Configurable Residential and Hostel subscription catalogue and lifecycle.
create table if not exists public.subscription_plans (
 id uuid primary key default gen_random_uuid(),
 workspace_type text not null check(workspace_type in ('residential','hostel')),
 name text not null,
 description text not null default '',
 monthly_price numeric(12,2) not null default 0 check(monthly_price>=0),
 yearly_price numeric(12,2) not null default 0 check(yearly_price>=0),
 currency text not null default 'INR' check(currency='INR'),
 max_units integer check(max_units is null or max_units>0),
 max_staff integer check(max_staff is null or max_staff>=0),
 features jsonb not null default '{}'::jsonb,
 is_active boolean not null default true,
 sort_order integer not null default 0,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 unique(workspace_type,name)
);

create table if not exists public.subscription_requests (
 id uuid primary key default gen_random_uuid(),
 property_id uuid not null references public.properties(id) on delete cascade,
 owner_id uuid not null references public.profiles(id) on delete cascade,
 plan_id uuid not null references public.subscription_plans(id),
 billing_cycle text not null check(billing_cycle in ('monthly','yearly')),
 status text not null default 'pending'
  check(status in ('pending','approved','rejected','withdrawn')),
 owner_note text not null default '',
 admin_note text not null default '',
 reviewed_by uuid references public.profiles(id),
 reviewed_at timestamptz,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);

create table if not exists public.workspace_subscriptions (
 id uuid primary key default gen_random_uuid(),
 property_id uuid not null references public.properties(id) on delete cascade,
 owner_id uuid not null references public.profiles(id) on delete cascade,
 plan_id uuid not null references public.subscription_plans(id),
 plan_name_snapshot text not null,
 workspace_type text not null check(workspace_type in ('residential','hostel')),
 billing_cycle text not null check(billing_cycle in ('monthly','yearly')),
 price_snapshot numeric(12,2) not null check(price_snapshot>=0),
 currency text not null default 'INR',
 status text not null default 'pending_payment'
  check(status in ('pending_payment','active','past_due','cancelled','expired')),
 starts_at timestamptz,
 renews_at timestamptz,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);

create unique index if not exists workspace_subscriptions_one_live_per_property
 on public.workspace_subscriptions(property_id)
 where status in ('pending_payment','active','past_due');

create table if not exists public.subscription_invoices (
 id uuid primary key default gen_random_uuid(),
 subscription_id uuid not null references public.workspace_subscriptions(id) on delete restrict,
 invoice_number text not null unique,
 amount numeric(12,2) not null check(amount>=0),
 currency text not null default 'INR',
 status text not null default 'issued'
  check(status in ('draft','issued','paid','void','overdue')),
 issued_at timestamptz not null default now(),
 due_at timestamptz,
 paid_at timestamptz,
 payment_method text,
 payment_reference text,
 recorded_by uuid references public.profiles(id),
 created_at timestamptz not null default now()
);

create index if not exists subscription_requests_owner_idx
 on public.subscription_requests(owner_id,status,created_at desc);
create index if not exists subscription_subscriptions_owner_idx
 on public.workspace_subscriptions(owner_id,status,created_at desc);
create index if not exists subscription_invoices_subscription_idx
 on public.subscription_invoices(subscription_id,issued_at desc);

alter table public.subscription_plans enable row level security;
alter table public.subscription_requests enable row level security;
alter table public.workspace_subscriptions enable row level security;
alter table public.subscription_invoices enable row level security;

drop policy if exists subscription_plans_public_read on public.subscription_plans;
create policy subscription_plans_public_read on public.subscription_plans
 for select to authenticated using(is_active or private.nook_is_admin());

drop policy if exists subscription_plans_admin_write on public.subscription_plans;
create policy subscription_plans_admin_write on public.subscription_plans
 for all to authenticated using(private.nook_is_admin())
 with check(private.nook_is_admin());

drop policy if exists subscription_requests_owner_select on public.subscription_requests;
create policy subscription_requests_owner_select on public.subscription_requests
 for select to authenticated using(owner_id=(select auth.uid()) or private.nook_is_admin());

drop policy if exists subscription_requests_owner_insert on public.subscription_requests;
create policy subscription_requests_owner_insert on public.subscription_requests
 for insert to authenticated with check(
  owner_id=(select auth.uid()) and private.nook_owns_property(property_id)
  and exists(select 1 from public.subscription_plans p where p.id=plan_id and p.is_active)
  and exists(select 1 from public.properties x where x.id=property_id
    and ((x.mode='hostel_pg' and exists(select 1 from public.subscription_plans p where p.id=plan_id and p.workspace_type='hostel'))
      or (x.mode='normal_rental' and exists(select 1 from public.subscription_plans p where p.id=plan_id and p.workspace_type='residential'))))
 );

drop policy if exists workspace_subscriptions_owner_select on public.workspace_subscriptions;
create policy workspace_subscriptions_owner_select on public.workspace_subscriptions
 for select to authenticated using(owner_id=(select auth.uid()) or private.nook_is_admin());

drop policy if exists workspace_subscriptions_admin_write on public.workspace_subscriptions;
create policy workspace_subscriptions_admin_write on public.workspace_subscriptions
 for all to authenticated using(private.nook_is_admin())
 with check(private.nook_is_admin());

drop policy if exists subscription_invoices_owner_select on public.subscription_invoices;
create policy subscription_invoices_owner_select on public.subscription_invoices
 for select to authenticated using(
  private.nook_is_admin() or exists(
   select 1 from public.workspace_subscriptions s
   where s.id=subscription_id and s.owner_id=(select auth.uid())
  )
 );

drop policy if exists subscription_invoices_admin_write on public.subscription_invoices;
create policy subscription_invoices_admin_write on public.subscription_invoices
 for all to authenticated using(private.nook_is_admin())
 with check(private.nook_is_admin());

revoke all on table public.subscription_plans,public.subscription_requests,
 public.workspace_subscriptions,public.subscription_invoices from anon;
grant select on public.subscription_plans to authenticated;
grant select,insert on public.subscription_requests to authenticated;
grant select on public.workspace_subscriptions,public.subscription_invoices to authenticated;
grant all on public.subscription_plans,public.subscription_requests,
 public.workspace_subscriptions,public.subscription_invoices to service_role;
