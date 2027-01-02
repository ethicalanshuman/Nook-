-- Residential agreements, deposit ledger, expenses and in-app notifications.
create table if not exists public.rental_agreements (
 id uuid primary key default gen_random_uuid(),
 membership_id uuid not null references public.memberships(id) on delete cascade,
 property_id uuid not null references public.properties(id) on delete cascade,
 owner_id uuid not null references public.profiles(id),
 tenant_id uuid not null references public.profiles(id),
 agreement_number text not null,
 start_date date not null,
 end_date date,
 monthly_rent numeric(12,2) not null check(monthly_rent>=0),
 security_deposit numeric(12,2) not null default 0 check(security_deposit>=0),
 terms text not null default '',
 document_url text,
 status text not null default 'draft'
  check(status in ('draft','pending_tenant','active','expired','terminated','rejected')),
 tenant_accepted_at timestamptz,
 owner_signed_at timestamptz,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 unique(property_id,agreement_number),
 check(end_date is null or end_date>=start_date)
);
create index if not exists rental_agreements_tenant_idx on public.rental_agreements(tenant_id,status,start_date desc);
create index if not exists rental_agreements_owner_idx on public.rental_agreements(owner_id,status,created_at desc);

create table if not exists public.deposit_transactions (
 id uuid primary key default gen_random_uuid(),
 membership_id uuid not null references public.memberships(id) on delete restrict,
 property_id uuid not null references public.properties(id) on delete cascade,
 owner_id uuid not null references public.profiles(id),
 tenant_id uuid not null references public.profiles(id),
 transaction_type text not null check(transaction_type in ('collected','refunded','adjustment')),
 amount numeric(12,2) not null check(amount>0),
 payment_method text not null default 'cash'
  check(payment_method in ('cash','upi_manual','bank_transfer','other_manual')),
 reference text,
 note text not null default '',
 recorded_at timestamptz not null default now(),
 created_at timestamptz not null default now()
);
create index if not exists deposit_transactions_membership_idx on public.deposit_transactions(membership_id,recorded_at desc);

create table if not exists public.property_expenses (
 id uuid primary key default gen_random_uuid(),
 property_id uuid not null references public.properties(id) on delete cascade,
 recorded_by uuid not null references public.profiles(id),
 category text not null check(category in ('maintenance','utilities','staff','cleaning','supplies','tax','insurance','other')),
 description text not null,
 amount numeric(12,2) not null check(amount>0),
 expense_date date not null default current_date,
 receipt_url text,
 vendor text,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index if not exists property_expenses_owner_idx on public.property_expenses(property_id,expense_date desc);

create table if not exists public.user_notifications (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 property_id uuid references public.properties(id) on delete cascade,
 title text not null,
 body text not null default '',
 category text not null default 'general'
  check(category in ('general','rent','payment','maintenance','agreement','listing','service','subscription')),
 read_at timestamptz,
 created_at timestamptz not null default now()
);
create index if not exists user_notifications_user_idx on public.user_notifications(user_id,created_at desc);

alter table public.rental_agreements enable row level security;
alter table public.deposit_transactions enable row level security;
alter table public.property_expenses enable row level security;
alter table public.user_notifications enable row level security;

drop policy if exists rental_agreements_related_select on public.rental_agreements;
create policy rental_agreements_related_select on public.rental_agreements
 for select to authenticated using(
  tenant_id=(select auth.uid()) or private.nook_owns_property(property_id)
 );
drop policy if exists rental_agreements_owner_insert on public.rental_agreements;
create policy rental_agreements_owner_insert on public.rental_agreements
 for insert to authenticated with check(
  owner_id=(select auth.uid()) and private.nook_owns_property(property_id)
  and exists(select 1 from public.memberships m where m.id=rental_agreements.membership_id
   and m.property_id=rental_agreements.property_id and m.user_id=rental_agreements.tenant_id)
 );
drop policy if exists rental_agreements_owner_update on public.rental_agreements;
create policy rental_agreements_owner_update on public.rental_agreements
 for update to authenticated using(private.nook_owns_property(property_id))
 with check(private.nook_owns_property(property_id));

drop policy if exists deposit_transactions_related_select on public.deposit_transactions;
create policy deposit_transactions_related_select on public.deposit_transactions
 for select to authenticated using(
  tenant_id=(select auth.uid()) or private.nook_owns_property(property_id)
 );
drop policy if exists deposit_transactions_owner_insert on public.deposit_transactions;
create policy deposit_transactions_owner_insert on public.deposit_transactions
 for insert to authenticated with check(
  owner_id=(select auth.uid()) and private.nook_owns_property(property_id)
  and exists(select 1 from public.memberships m where m.id=deposit_transactions.membership_id
   and m.property_id=deposit_transactions.property_id and m.user_id=deposit_transactions.tenant_id)
 );

drop policy if exists property_expenses_owner_access on public.property_expenses;
create policy property_expenses_owner_access on public.property_expenses
 for all to authenticated using(private.nook_owns_property(property_id))
 with check(recorded_by=(select auth.uid()) and private.nook_owns_property(property_id));

drop policy if exists user_notifications_select_self on public.user_notifications;
create policy user_notifications_select_self on public.user_notifications
 for select to authenticated using(user_id=(select auth.uid()));
drop policy if exists user_notifications_update_self on public.user_notifications;
create policy user_notifications_update_self on public.user_notifications
 for update to authenticated using(user_id=(select auth.uid()))
 with check(user_id=(select auth.uid()));

create or replace function public.nook_record_deposit_transaction(
 p_membership_id uuid,p_owner_id uuid,p_transaction_type text,p_amount numeric,
 p_payment_method text default 'cash',p_reference text default null,p_note text default ''
)
returns uuid language plpgsql security definer set search_path=''
as $$
declare
 v_member public.memberships%rowtype;
 v_balance numeric(12,2);
 v_id uuid;
begin
 if p_owner_id<>(select auth.uid()) then
  raise exception 'Owner identity mismatch' using errcode='42501';
 end if;
 if p_transaction_type not in ('collected','refunded','adjustment')
  or p_amount is null or p_amount<=0 then
  raise exception 'Invalid deposit transaction' using errcode='22023';
 end if;
 if p_payment_method not in ('cash','upi_manual','bank_transfer','other_manual') then
  raise exception 'Invalid deposit payment method' using errcode='22023';
 end if;
 select * into v_member from public.memberships where id=p_membership_id for update;
 if not found or not private.nook_owns_property(v_member.property_id) then
  raise exception 'Owner is not authorised for this membership' using errcode='42501';
 end if;
 select coalesce(sum(case when transaction_type='collected' then amount
  when transaction_type='refunded' then -amount
  else amount end),0)
 into v_balance from public.deposit_transactions where membership_id=p_membership_id;
 if p_transaction_type='refunded' and p_amount>v_balance then
  raise exception 'Refund exceeds the recorded refundable deposit balance' using errcode='22023';
 end if;
 insert into public.deposit_transactions(
  membership_id,property_id,owner_id,tenant_id,transaction_type,amount,payment_method,reference,note
 ) values(
  p_membership_id,v_member.property_id,p_owner_id,v_member.user_id,
  p_transaction_type,p_amount,p_payment_method,nullif(trim(coalesce(p_reference,'')),''),
  left(trim(coalesce(p_note,'')),1000)
 ) returning id into v_id;
 insert into public.audit_events(actor_id,property_id,action,entity_type,entity_id,metadata)
 values(p_owner_id,v_member.property_id,'deposit_'||p_transaction_type,
  'deposit_transaction',v_id,jsonb_build_object('membership_id',p_membership_id,'amount',p_amount));
 return v_id;
end;
$$;
revoke all on function public.nook_record_deposit_transaction(uuid,uuid,text,numeric,text,text,text) from public,anon;
grant execute on function public.nook_record_deposit_transaction(uuid,uuid,text,numeric,text,text,text) to authenticated;

revoke all on table public.rental_agreements,public.deposit_transactions,
 public.property_expenses,public.user_notifications from anon;
grant select,insert,update on table public.rental_agreements to authenticated;
grant select,insert on table public.deposit_transactions to authenticated;
grant select,insert,update,delete on table public.property_expenses to authenticated;
grant select,update on table public.user_notifications to authenticated;
grant all on table public.rental_agreements,public.deposit_transactions,
 public.property_expenses,public.user_notifications to service_role;
