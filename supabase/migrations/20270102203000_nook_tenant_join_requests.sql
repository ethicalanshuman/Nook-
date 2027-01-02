-- NOOK tenant join requests and atomic owner approval.
do $
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.units'::regclass
      and conname = 'units_property_id_id_key'
  ) then
    alter table public.units
      add constraint units_property_id_id_key unique (property_id, id);
  end if;
end
$;

create table if not exists public.property_join_requests (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  tenant_id uuid not null references public.profiles(id) on delete cascade,
  requested_unit_id uuid,
  requested_bed_id uuid,
  requested_message text not null default '',
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected', 'withdrawn')),
  reviewed_by uuid references public.profiles(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(property_id, tenant_id),
  constraint join_request_unit_property_fk
    foreign key (property_id, requested_unit_id)
    references public.units(property_id, id)
    on delete set null (requested_unit_id),
  constraint join_request_bed_property_fk
    foreign key (property_id, requested_bed_id)
    references public.hostel_beds(property_id, id)
    on delete set null (requested_bed_id)
);

create index if not exists property_join_requests_owner_idx
  on public.property_join_requests(property_id, status, created_at desc);
create index if not exists property_join_requests_tenant_idx
  on public.property_join_requests(tenant_id, created_at desc);
create unique index if not exists properties_building_code_hash_unique
  on public.properties(building_code_hash)
  where building_code_hash is not null;

alter table public.property_join_requests enable row level security;
revoke all on table public.property_join_requests from anon, authenticated;
grant select on table public.property_join_requests to authenticated;
grant all on table public.property_join_requests to service_role;

drop policy if exists property_join_requests_select_related on public.property_join_requests;
create policy property_join_requests_select_related
on public.property_join_requests for select to authenticated
using (
  tenant_id = (select auth.uid())
  or private.nook_owns_property(property_id)
);

drop policy if exists property_join_requests_owner_update on public.property_join_requests;
create policy property_join_requests_owner_update
on public.property_join_requests for update to authenticated
using (private.nook_owns_property(property_id))
with check (private.nook_owns_property(property_id));

-- Invoked only from a JWT-verified Edge Function using the service-role key.
-- The transaction locks the request, creates the membership and reserves the bed atomically.
create or replace function public.nook_approve_join_request(
  p_request_id uuid,
  p_owner_id uuid,
  p_unit_id uuid default null,
  p_bed_id uuid default null,
  p_rent_amount numeric default 0,
  p_security_deposit numeric default 0
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_request public.property_join_requests%rowtype;
  v_property public.properties%rowtype;
  v_membership_id uuid;
begin
  if p_rent_amount < 0 or p_security_deposit < 0 then
    raise exception 'Amounts cannot be negative' using errcode = '22023';
  end if;

  select * into v_request
  from public.property_join_requests
  where id = p_request_id
  for update;

  if not found or v_request.status <> 'pending' then
    raise exception 'Join request is no longer pending' using errcode = 'P0002';
  end if;

  select * into v_property
  from public.properties
  where id = v_request.property_id
  for update;

  if not found or v_property.owner_id <> p_owner_id then
    raise exception 'Owner is not authorised for this property' using errcode = '42501';
  end if;

  if exists (
    select 1 from public.memberships
    where property_id = v_request.property_id
      and user_id = v_request.tenant_id
      and status in ('invited', 'pending', 'active')
  ) then
    raise exception 'Tenant already has a membership for this property' using errcode = '23505';
  end if;

  if p_bed_id is not null then
    update public.hostel_beds
    set status = 'occupied', updated_at = now()
    where id = p_bed_id
      and property_id = v_request.property_id
      and status = 'vacant'
      and is_active = true;
    if not found then
      raise exception 'Selected bed is not available' using errcode = '23514';
    end if;
  end if;

  insert into public.memberships (
    property_id, unit_id, user_id, status, start_date,
    rent_amount, security_deposit, bed_id
  ) values (
    v_request.property_id, p_unit_id, v_request.tenant_id, 'active',
    current_date, p_rent_amount, p_security_deposit, p_bed_id
  ) returning id into v_membership_id;

  update public.property_join_requests
  set status = 'approved', reviewed_by = p_owner_id,
      reviewed_at = now(), updated_at = now()
  where id = p_request_id;

  insert into public.audit_events (
    actor_id, property_id, action, entity_type, entity_id, metadata
  ) values (
    p_owner_id, v_request.property_id, 'tenant_join_approved',
    'membership', v_membership_id,
    jsonb_build_object('join_request_id', p_request_id, 'tenant_id', v_request.tenant_id)
  );

  return v_membership_id;
end;
$$;

revoke all on function public.nook_approve_join_request(uuid, uuid, uuid, uuid, numeric, numeric)
from public, anon, authenticated;
grant execute on function public.nook_approve_join_request(uuid, uuid, uuid, uuid, numeric, numeric)
to service_role;

-- Expose no anonymous table access. The Edge Function owns tenant submissions.
