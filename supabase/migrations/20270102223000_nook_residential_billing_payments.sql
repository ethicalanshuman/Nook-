-- Residential billing and tenant payment evidence workflows.
alter table public.payment_submissions
  add column if not exists proof_url text,
  add column if not exists payer_note text not null default '';

create or replace function public.nook_create_residential_bill(
  p_membership_id uuid,
  p_owner_id uuid,
  p_period_start date,
  p_period_end date,
  p_due_date date,
  p_rent_amount numeric,
  p_utility_amount numeric default 0,
  p_fees_amount numeric default 0,
  p_credits_amount numeric default 0
)
returns uuid
language plpgsql
security definer
set search_path=''
as $$
declare
  v_member public.memberships%rowtype;
  v_bill_id uuid;
begin
  if p_owner_id <> (select auth.uid()) then
    raise exception 'Owner identity mismatch' using errcode='42501';
  end if;
  if p_period_start is null or p_period_end < p_period_start or p_due_date is null then
    raise exception 'Invalid billing period or due date' using errcode='22023';
  end if;
  if p_rent_amount < 0 or p_utility_amount < 0 or p_fees_amount < 0 or p_credits_amount < 0 then
    raise exception 'Bill components cannot be negative' using errcode='22023';
  end if;
  select * into v_member from public.memberships
  where id=p_membership_id for update;
  if not found or v_member.status <> 'active'::public.membership_status then
    raise exception 'Active tenant membership not found' using errcode='P0002';
  end if;
  if not private.nook_owns_property(v_member.property_id) then
    raise exception 'Owner is not authorised for this tenant' using errcode='42501';
  end if;
  if exists (
    select 1 from public.bills
    where membership_id=p_membership_id
      and period_start=p_period_start and period_end=p_period_end
      and status <> 'void'::public.bill_status
  ) then
    raise exception 'A bill already exists for this tenant and billing period' using errcode='23505';
  end if;

  insert into public.bills(
    membership_id,period_start,period_end,rent_amount,utility_amount,
    fees_amount,credits_amount,status,due_date,created_by
  ) values (
    p_membership_id,p_period_start,p_period_end,p_rent_amount,p_utility_amount,
    p_fees_amount,p_credits_amount,'issued'::public.bill_status,p_due_date,p_owner_id
  ) returning id into v_bill_id;

  insert into public.bill_line_items(bill_id,category,label,quantity,unit_price,amount)
  values
    (v_bill_id,'rent','Monthly rent',1,p_rent_amount,p_rent_amount),
    (v_bill_id,'electricity','Electricity charges',1,p_utility_amount,p_utility_amount),
    (v_bill_id,'other','Additional charges',1,p_fees_amount,p_fees_amount),
    (v_bill_id,'credit','Credits / adjustments',1,p_credits_amount,p_credits_amount);

  insert into public.audit_events(actor_id,property_id,action,entity_type,entity_id,metadata)
  values(p_owner_id,v_member.property_id,'residential_bill_created','bill',v_bill_id,
    jsonb_build_object('membership_id',p_membership_id,'period_start',p_period_start,'period_end',p_period_end));
  return v_bill_id;
end;
$$;

create or replace function public.nook_submit_payment_evidence(
  p_bill_id uuid,
  p_tenant_id uuid,
  p_amount numeric,
  p_method text,
  p_reference text default null,
  p_proof_url text default null,
  p_payer_note text default ''
)
returns uuid
language plpgsql
security definer
set search_path=''
as $$
declare
  v_bill public.bills%rowtype;
  v_member public.memberships%rowtype;
  v_paid numeric(12,2);
  v_payment_id uuid;
begin
  if p_tenant_id <> (select auth.uid()) then
    raise exception 'Tenant identity mismatch' using errcode='42501';
  end if;
  if p_amount is null or p_amount <= 0 then
    raise exception 'Payment amount must be greater than zero' using errcode='22023';
  end if;
  if p_method not in ('upi','bank_transfer','cash','other') then
    raise exception 'Unsupported payment method' using errcode='22023';
  end if;
  select * into v_bill from public.bills where id=p_bill_id for update;
  if not found or v_bill.status in ('draft'::public.bill_status,'void'::public.bill_status) then
    raise exception 'Issued bill not found' using errcode='P0002';
  end if;
  select * into v_member from public.memberships where id=v_bill.membership_id;
  if not found or v_member.user_id <> p_tenant_id or v_member.status <> 'active'::public.membership_status then
    raise exception 'Tenant is not authorised for this bill' using errcode='42501';
  end if;
  select coalesce(sum(amount),0) into v_paid
  from public.payment_submissions
  where bill_id=p_bill_id and status in ('verified'::public.payment_status,'pending'::public.payment_status);
  if p_amount > greatest(v_bill.total_amount-v_paid,0) then
    raise exception 'Payment exceeds the remaining amount' using errcode='22023';
  end if;

  insert into public.payment_submissions(
    bill_id,tenant_id,amount,method,reference,status,proof_url,payer_note
  ) values (
    p_bill_id,p_tenant_id,p_amount,p_method,
    nullif(trim(coalesce(p_reference,'')),''),
    'pending'::public.payment_status,
    nullif(trim(coalesce(p_proof_url,'')),''),
    left(trim(coalesce(p_payer_note,'')),1000)
  ) returning id into v_payment_id;

  insert into public.audit_events(actor_id,property_id,action,entity_type,entity_id,metadata)
  values(p_tenant_id,v_member.property_id,'tenant_payment_evidence_submitted',
    'payment_submission',v_payment_id,jsonb_build_object('bill_id',p_bill_id,'amount',p_amount));
  return v_payment_id;
end;
$$;

create or replace function public.nook_review_payment_evidence(
  p_payment_id uuid,
  p_owner_id uuid,
  p_decision text,
  p_owner_note text default ''
)
returns boolean
language plpgsql
security definer
set search_path=''
as $$
declare
  v_payment public.payment_submissions%rowtype;
  v_bill public.bills%rowtype;
  v_member public.memberships%rowtype;
  v_paid numeric(12,2);
begin
  if p_owner_id <> (select auth.uid()) then
    raise exception 'Owner identity mismatch' using errcode='42501';
  end if;
  if p_decision not in ('verified','rejected') then
    raise exception 'Invalid payment review decision' using errcode='22023';
  end if;
  select * into v_payment from public.payment_submissions where id=p_payment_id for update;
  if not found or v_payment.status <> 'pending'::public.payment_status then
    raise exception 'Pending payment evidence not found' using errcode='P0002';
  end if;
  select * into v_bill from public.bills where id=v_payment.bill_id for update;
  select * into v_member from public.memberships where id=v_bill.membership_id;
  if not private.nook_owns_property(v_member.property_id) then
    raise exception 'Owner is not authorised for this payment' using errcode='42501';
  end if;

  update public.payment_submissions
  set status=p_decision::public.payment_status,
      reviewed_by=p_owner_id,reviewed_at=now(),
      payer_note=left(coalesce(p_owner_note,payer_note),1000)
  where id=p_payment_id;

  select coalesce(sum(amount),0) into v_paid
  from public.payment_submissions
  where bill_id=v_bill.id and status='verified'::public.payment_status;

  if v_paid >= v_bill.total_amount then
    update public.bills set status='paid'::public.bill_status where id=v_bill.id;
  elsif v_paid > 0 then
    update public.bills set status='partially_paid'::public.bill_status where id=v_bill.id;
  elsif v_bill.status='paid'::public.bill_status or v_bill.status='partially_paid'::public.bill_status then
    update public.bills set status='issued'::public.bill_status where id=v_bill.id;
  end if;

  insert into public.audit_events(actor_id,property_id,action,entity_type,entity_id,metadata)
  values(p_owner_id,v_member.property_id,'tenant_payment_'+p_decision,
    'payment_submission',p_payment_id,jsonb_build_object('bill_id',v_bill.id,'owner_note',left(coalesce(p_owner_note,''),1000)));
  return true;
end;
$$;

revoke all on function public.nook_create_residential_bill(uuid,uuid,date,date,date,numeric,numeric,numeric,numeric) from public,anon;
revoke all on function public.nook_submit_payment_evidence(uuid,uuid,numeric,text,text,text,text) from public,anon;
revoke all on function public.nook_review_payment_evidence(uuid,uuid,text,text) from public,anon;
grant execute on function public.nook_create_residential_bill(uuid,uuid,date,date,date,numeric,numeric,numeric,numeric) to authenticated;
grant execute on function public.nook_submit_payment_evidence(uuid,uuid,numeric,text,text,text,text) to authenticated;
grant execute on function public.nook_review_payment_evidence(uuid,uuid,text,text) to authenticated;
