-- NOOK marketplace: public listings, enquiries, visits, providers and service bookings.
alter table public.properties
  add column if not exists listing_submitted_at timestamptz;

create table if not exists public.property_listing_details (
  property_id uuid primary key references public.properties(id) on delete cascade,
  description text not null default '',
  furnished_status text not null default 'unspecified'
    check (furnished_status in ('unspecified','unfurnished','semi_furnished','fully_furnished')),
  bedrooms integer check (bedrooms is null or bedrooms between 0 and 30),
  bathrooms integer check (bathrooms is null or bathrooms between 0 and 30),
  area_sqft numeric(12,2) check (area_sqft is null or area_sqft > 0),
  amenities text[] not null default '{}',
  media_urls text[] not null default '{}',
  video_urls text[] not null default '{}',
  available_from date,
  security_deposit numeric(12,2) not null default 0 check (security_deposit >= 0),
  updated_at timestamptz not null default now()
);

create table if not exists public.property_enquiries (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  requester_id uuid not null references public.profiles(id) on delete cascade,
  owner_id uuid not null references public.profiles(id),
  message text not null default '',
  preferred_contact text not null default 'email'
    check (preferred_contact in ('email','phone','in_app')),
  status text not null default 'new'
    check (status in ('new','contacted','visit_scheduled','application','closed','spam')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(property_id, requester_id, status) deferrable initially immediate
);

create table if not exists public.property_visit_requests (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  requester_id uuid not null references public.profiles(id) on delete cascade,
  owner_id uuid not null references public.profiles(id),
  requested_at timestamptz not null,
  message text not null default '',
  status text not null default 'requested'
    check (status in ('requested','confirmed','declined','completed','cancelled')),
  owner_note text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (requested_at > created_at - interval '1 year')
);

create table if not exists public.saved_properties (
  user_id uuid not null references public.profiles(id) on delete cascade,
  property_id uuid not null references public.properties(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(user_id,property_id)
);

create table if not exists public.service_providers (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  business_name text not null,
  biography text not null default '',
  phone text,
  email text,
  city text not null,
  service_areas text[] not null default '{}',
  verification_status text not null default 'pending'
    check (verification_status in ('pending','verified','rejected','suspended')),
  status text not null default 'active'
    check (status in ('active','inactive')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(user_id)
);

create table if not exists public.service_catalog (
  id uuid primary key default gen_random_uuid(),
  provider_id uuid not null references public.service_providers(id) on delete cascade,
  name text not null,
  category text not null
    check (category in ('electrician','plumber','carpenter','cleaning','painting','ac_repair','appliance_repair','general_maintenance')),
  description text not null default '',
  base_price numeric(12,2) not null default 0 check (base_price >= 0),
  pricing_unit text not null default 'per_visit'
    check (pricing_unit in ('per_visit','per_hour','per_item','quote')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.service_bookings (
  id uuid primary key default gen_random_uuid(),
  service_id uuid not null references public.service_catalog(id),
  provider_id uuid not null references public.service_providers(id),
  requester_id uuid not null references public.profiles(id),
  property_id uuid references public.properties(id) on delete set null,
  service_address text not null,
  issue_detail text not null,
  requested_at timestamptz not null,
  quoted_amount numeric(12,2) check (quoted_amount is null or quoted_amount >= 0),
  final_amount numeric(12,2) check (final_amount is null or final_amount >= 0),
  status text not null default 'requested'
    check (status in ('requested','accepted','scheduled','in_progress','completed','cancelled','rejected')),
  requester_note text not null default '',
  provider_note text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists property_enquiries_owner_status_idx
  on public.property_enquiries(owner_id,status,created_at desc);
create index if not exists property_visit_requests_owner_idx
  on public.property_visit_requests(owner_id,status,requested_at);
create index if not exists saved_properties_user_idx
  on public.saved_properties(user_id,created_at desc);
create index if not exists service_providers_city_idx
  on public.service_providers(city,verification_status,status);
create index if not exists service_catalog_category_idx
  on public.service_catalog(category,is_active);
create index if not exists service_bookings_requester_idx
  on public.service_bookings(requester_id,status,created_at desc);
create index if not exists service_bookings_provider_idx
  on public.service_bookings(provider_id,status,requested_at);

create or replace function private.nook_is_published_property(p_property_id uuid)
returns boolean language sql stable security definer set search_path=''
as $$
  select exists(select 1 from public.properties
    where id=p_property_id and status='published'::public.property_status);
$$;

create or replace function private.nook_is_verified_provider(p_provider_id uuid)
returns boolean language sql stable security definer set search_path=''
as $$
  select exists(select 1 from public.service_providers
    where id=p_provider_id and verification_status='verified' and status='active');
$$;

create or replace function private.nook_owns_provider(p_provider_id uuid)
returns boolean language sql stable security definer set search_path=''
as $$
  select exists(select 1 from public.service_providers
    where id=p_provider_id and user_id=(select auth.uid()));
$$;

revoke all on function private.nook_is_published_property(uuid) from public;
revoke all on function private.nook_is_verified_provider(uuid) from public;
revoke all on function private.nook_owns_provider(uuid) from public;
grant execute on function private.nook_is_published_property(uuid) to anon,authenticated,service_role;
grant execute on function private.nook_is_verified_provider(uuid) to anon,authenticated,service_role;
grant execute on function private.nook_owns_provider(uuid) to authenticated,service_role;

alter table public.property_listing_details enable row level security;
alter table public.property_enquiries enable row level security;
alter table public.property_visit_requests enable row level security;
alter table public.saved_properties enable row level security;
alter table public.service_providers enable row level security;
alter table public.service_catalog enable row level security;
alter table public.service_bookings enable row level security;

-- Only a published property can reveal listing detail to the marketplace.
drop policy if exists listing_details_public_read on public.property_listing_details;
create policy listing_details_public_read on public.property_listing_details
for select to anon,authenticated
using (private.nook_is_published_property(property_id));
drop policy if exists listing_details_owner_write on public.property_listing_details;
create policy listing_details_owner_write on public.property_listing_details
for all to authenticated
using (private.nook_owns_property(property_id))
with check (private.nook_owns_property(property_id));

drop policy if exists property_enquiries_requester_insert on public.property_enquiries;
create policy property_enquiries_requester_insert on public.property_enquiries
for insert to authenticated
with check (requester_id=(select auth.uid()) and private.nook_is_published_property(property_id));
drop policy if exists property_enquiries_related_select on public.property_enquiries;
create policy property_enquiries_related_select on public.property_enquiries
for select to authenticated
using (requester_id=(select auth.uid()) or private.nook_owns_property(property_id));
drop policy if exists property_enquiries_owner_update on public.property_enquiries;
create policy property_enquiries_owner_update on public.property_enquiries
for update to authenticated using(private.nook_owns_property(property_id))
with check(private.nook_owns_property(property_id));

drop policy if exists property_visits_requester_insert on public.property_visit_requests;
create policy property_visits_requester_insert on public.property_visit_requests
for insert to authenticated
with check (requester_id=(select auth.uid()) and private.nook_is_published_property(property_id));
drop policy if exists property_visits_related_select on public.property_visit_requests;
create policy property_visits_related_select on public.property_visit_requests
for select to authenticated
using(requester_id=(select auth.uid()) or private.nook_owns_property(property_id));
drop policy if exists property_visits_owner_update on public.property_visit_requests;
create policy property_visits_owner_update on public.property_visit_requests
for update to authenticated using(private.nook_owns_property(property_id))
with check(private.nook_owns_property(property_id));

drop policy if exists saved_properties_owner_access on public.saved_properties;
create policy saved_properties_owner_access on public.saved_properties
for all to authenticated
using(user_id=(select auth.uid()))
with check(user_id=(select auth.uid()));

drop policy if exists service_providers_public_read on public.service_providers;
create policy service_providers_public_read on public.service_providers
for select to anon,authenticated using(verification_status='verified' and status='active');
drop policy if exists service_providers_self_read on public.service_providers;
create policy service_providers_self_read on public.service_providers
for select to authenticated using(user_id=(select auth.uid()));
drop policy if exists service_providers_self_write on public.service_providers;
create policy service_providers_self_write on public.service_providers
for all to authenticated using(user_id=(select auth.uid()))
with check(user_id=(select auth.uid()));

drop policy if exists service_catalog_public_read on public.service_catalog;
create policy service_catalog_public_read on public.service_catalog
for select to anon,authenticated
using(is_active and private.nook_is_verified_provider(provider_id));
drop policy if exists service_catalog_provider_write on public.service_catalog;
create policy service_catalog_provider_write on public.service_catalog
for all to authenticated
using(private.nook_owns_provider(provider_id))
with check(private.nook_owns_provider(provider_id));

drop policy if exists service_bookings_related_select on public.service_bookings;
create policy service_bookings_related_select on public.service_bookings
for select to authenticated
using(requester_id=(select auth.uid()) or private.nook_owns_provider(provider_id));
drop policy if exists service_bookings_requester_insert on public.service_bookings;
create policy service_bookings_requester_insert on public.service_bookings
for insert to authenticated
with check(requester_id=(select auth.uid()) and private.nook_is_verified_provider(provider_id));
drop policy if exists service_bookings_participant_update on public.service_bookings;
create policy service_bookings_participant_update on public.service_bookings
for update to authenticated
using(requester_id=(select auth.uid()) or private.nook_owns_provider(provider_id))
with check(requester_id=(select auth.uid()) or private.nook_owns_provider(provider_id));

-- Safe public view: no building-code hash, owner phone/email, internal status or private identifiers.
create or replace view public.discover_listings
with (security_barrier=true)
as
select
  p.id,
  p.name,
  p.mode,
  p.category,
  p.address,
  coalesce(d.description,'') as description,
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
    where u.property_id=p.id and u.is_active=true and u.base_rent>0
      and u.unit_type<>'floor'
  ),0) as starting_rent,
  owner.display_name as owner_name,
  p.created_at
from public.properties p
join public.profiles owner on owner.id=p.owner_id
left join public.property_listing_details d on d.property_id=p.id
where p.status='published'::public.property_status;

revoke all on public.discover_listings from public;
grant select on public.discover_listings to anon,authenticated;

-- Do not expose private operational tables to anonymous REST clients.
revoke all on table public.property_listing_details,public.property_enquiries,
  public.property_visit_requests,public.saved_properties,public.service_providers,
  public.service_catalog,public.service_bookings from anon;
grant select,insert,update,delete on table public.property_listing_details,
  public.property_enquiries,public.property_visit_requests,public.saved_properties,
  public.service_providers,public.service_catalog,public.service_bookings to authenticated;
grant select on table public.service_providers,public.service_catalog to anon;

-- Explicitly permit only the safe public listing view to anonymous clients.
grant usage on schema public to anon,authenticated;
