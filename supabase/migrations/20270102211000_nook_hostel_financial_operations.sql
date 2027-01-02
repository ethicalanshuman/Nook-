-- Atomic hostel checkout and owner-recorded manual cash/transfer receipts.
create or replace function public.nook_checkout_hostel_membership(
  p_membership_id uuid,
  p_owner_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_member public.memberships%rowtype;
begin
  select * into v_member
  from public.memberships
  where id = p_membership_id
  for update;

  if not found or v_member.status <> 'active'::public.membership_status then
    raise exception 'Active membership not found' using errcode = 'P0002';
  end if;
  if p_owner_id <> (select auth.uid())
     or not private.nook_owns_property(v_member.property_id) then
    raise exception 'Owner is not authorised for this resident' using errcode = '42501';
  end if;

  update public.memberships
  set status = 'ended'::public.membership_status,
      end_date = current_date,
      updated_at = now()
  where id = p_membership_id;

  if v_member.bed_id is not null then
    update public.hostel_beds
    set status = 'vacant', updated_at = now()
    where id = v_member.bed_id
      and property_id = v_member.property_id
      and status = 'occupied';
  end if;

  insert into public.audit_events(actor_id,property_id,action,entity_type,entity_id,metadata)
  values(p_owner_id,v_member.property_id,'hostel_resident_checked_out',
    'membership',p_membership_id,jsonb_build_object('bed_id',v_member.bed_id));

  return true;
end;
$$;

revoke all on function public.nook_checkout_hostel_membership(uuid,uuid) from public,anon;
grant execute on function public.nook_checkout_hostel_membership(uuid,uuid) to authenticated;

create or replace function public.nook_record_manual_payment(
  p_bill_id uuid,
  p_owner_id uuid,
  p_amount numeric,
  p_method text default 'cash',
  p_reference text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_bill public.bills%rowtype;
  v_property_id uuid;
  v_paid numeric(12,2);
  v_payment_id uuid;
  v_remaining numeric(12,2);
begin
  if p_owner_id <> (select auth.uid()) then
    raise exception 'Owner identity mismatch' using errcode = '42501';
  end if;
  if p_amount is null or p_amount <= 0 then
    raise exception 'Receipt amount must be greater than zero' using errcode = '22023';
  end if;
  if p_method not in ('cash','bank_transfer','upi_manual','other_manual') then
    raise exception 'Unsupported manual payment method' using errcode = '22023';
  end if;

  select b.* into v_bill
  from public.bills b
  where b.id = p_bill_id
  for update;

  if not found or v_bill.status in ('draft'::public.bill_status,'void'::public.bill_status) then
    raise exception 'An issued bill is required' using errcode = 'P0002';
  end if;

  select m.property_id into v_property_id
  from public.memberships m where m.id = v_bill.membership_id;
  if not private.nook_owns_property(v_property_id) then
    raise exception 'Owner is not authorised for this bill' using errcode = '42501';
  end if;

  select coalesce(sum(ps.amount),0) into v_paid
  from public.payment_submissions ps
  where ps.bill_id = p_bill_id
    and ps.status = 'verified'::public.payment_status;

  v_remaining := v_bill.total_amount - v_paid;
  if p_amount > v_remaining then
    raise exception 'Receipt is greater than the outstanding bill amount' using errcode = '22023';
  end if;

  insert into public.payment_submissions(
    bill_id,tenant_id,amount,method,reference,status,reviewed_by,reviewed_at
  ) values (
    p_bill_id,
    (select m.user_id from public.memberships m where m.id=v_bill.membership_id),
    p_amount,p_method,nullif(trim(coalesce(p_reference,'')),''),
    'verified'::public.payment_status,p_owner_id,now()
  ) returning id into v_payment_id;

  v_paid := v_paid + p_amount;
  update public.bills
  set status = case
    when v_paid >= v_bill.total_amount then 'paid'::public.bill_status
    else 'partially_paid'::public.bill_status
  end
  where id=p_bill_id;

  insert into public.audit_events(actor_id,property_id,action,entity_type,entity_id,metadata)
  values(p_owner_id,v_property_id,'manual_payment_recorded',
    'payment_submission',v_payment_id,
    jsonb_build_object('bill_id',p_bill_id,'amount',p_amount,'method',p_method));

  return v_payment_id;
end;
$$;

revoke all on function public.nook_record_manual_payment(uuid,uuid,numeric,text,text) from public,anon;
grant execute on function public.nook_record_manual_payment(uuid,uuid,numeric,text,text) to authenticated;
