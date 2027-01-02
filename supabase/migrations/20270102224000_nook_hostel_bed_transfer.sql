create or replace function public.nook_transfer_hostel_bed(
 p_membership_id uuid,
 p_owner_id uuid,
 p_new_bed_id uuid
)
returns boolean
language plpgsql
security definer
set search_path=''
as $$
declare
 v_member public.memberships%rowtype;
 v_new_bed public.hostel_beds%rowtype;
begin
 if p_owner_id<>(select auth.uid()) then
  raise exception 'Owner identity mismatch' using errcode='42501';
 end if;
 select * into v_member from public.memberships
  where id=p_membership_id for update;
 if not found or v_member.status<>'active'::public.membership_status then
  raise exception 'Active resident membership not found' using errcode='P0002';
 end if;
 if not private.nook_owns_property(v_member.property_id) then
  raise exception 'Owner is not authorised for this resident' using errcode='42501';
 end if;
 select * into v_new_bed from public.hostel_beds
  where id=p_new_bed_id and property_id=v_member.property_id
  for update;
 if not found or v_new_bed.status<>'vacant' or not v_new_bed.is_active then
  raise exception 'Selected bed is not vacant and available' using errcode='23514';
 end if;
 if v_member.bed_id=p_new_bed_id then
  raise exception 'Resident already occupies this bed' using errcode='22023';
 end if;
 if v_member.bed_id is not null then
  update public.hostel_beds set status='vacant',updated_at=now()
   where id=v_member.bed_id and property_id=v_member.property_id;
 end if;
 update public.hostel_beds set status='occupied',updated_at=now()
  where id=p_new_bed_id;
 update public.memberships set bed_id=p_new_bed_id,unit_id=v_new_bed.room_unit_id,updated_at=now()
  where id=p_membership_id;
 insert into public.audit_events(actor_id,property_id,action,entity_type,entity_id,metadata)
 values(p_owner_id,v_member.property_id,'hostel_bed_transferred','membership',p_membership_id,
  jsonb_build_object('old_bed_id',v_member.bed_id,'new_bed_id',p_new_bed_id));
 return true;
end;
$$;
revoke all on function public.nook_transfer_hostel_bed(uuid,uuid,uuid) from public,anon;
grant execute on function public.nook_transfer_hostel_bed(uuid,uuid,uuid) to authenticated;
