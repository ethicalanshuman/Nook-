-- Enforce moderation boundaries and provider/booking verification server-side.
grant usage on schema private to anon, authenticated, service_role;

create or replace function private.guard_property_moderation()
returns trigger
language plpgsql
security definer
set search_path=''
as $$
begin
  if (select auth.uid()) is not null
     and new.owner_id=(select auth.uid()) then
    if new.status in ('published'::public.property_status,
                      'rejected'::public.property_status,
                      'suspended'::public.property_status) then
      raise exception 'Only NOOK moderation can publish, reject or suspend a property'
        using errcode='42501';
    end if;
    if tg_op='UPDATE'
       and old.status='published'::public.property_status
       and (
         new.name is distinct from old.name
         or new.mode is distinct from old.mode
         or new.category is distinct from old.category
         or new.address is distinct from old.address
       ) then
      new.status='pending_review'::public.property_status;
      new.listing_submitted_at=now();
    end if;
  end if;
  return new;
end;
$$;
drop trigger if exists guard_property_moderation on public.properties;
create trigger guard_property_moderation
before insert or update on public.properties
for each row execute function private.guard_property_moderation();

create or replace function private.guard_provider_verification()
returns trigger
language plpgsql
security definer
set search_path=''
as $$
begin
  if (select auth.uid()) is not null then
    if tg_op='INSERT' then
      new.verification_status='pending';
      new.status='active';
    else
      new.verification_status=old.verification_status;
      new.status=old.status;
      new.user_id=old.user_id;
    end if;
  end if;
  return new;
end;
$$;
drop trigger if exists guard_provider_verification on public.service_providers;
create trigger guard_provider_verification
before insert or update on public.service_providers
for each row execute function private.guard_provider_verification();

-- Bookings change status only through the JWT-verified Edge Function, which checks both parties.
drop policy if exists service_bookings_participant_update on public.service_bookings;
revoke update on table public.service_bookings from anon,authenticated;
grant select,insert on table public.service_bookings to authenticated;

revoke all on function private.guard_property_moderation() from public,anon,authenticated;
revoke all on function private.guard_provider_verification() from public,anon,authenticated;
