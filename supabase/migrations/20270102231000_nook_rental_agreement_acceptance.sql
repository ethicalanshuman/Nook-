create or replace function public.nook_send_rental_agreement(p_agreement_id uuid,p_owner_id uuid)
returns boolean language plpgsql security definer set search_path=''
as $$
declare v_agreement public.rental_agreements%rowtype;
begin
 if p_owner_id<>(select auth.uid()) then raise exception 'Owner identity mismatch' using errcode='42501'; end if;
 select * into v_agreement from public.rental_agreements where id=p_agreement_id for update;
 if not found or not private.nook_owns_property(v_agreement.property_id) then
  raise exception 'Agreement not found for this owner' using errcode='42501';
 end if;
 if v_agreement.status not in ('draft','rejected') then
  raise exception 'Only draft or rejected agreements can be sent' using errcode='22023';
 end if;
 update public.rental_agreements set status='pending_tenant',owner_signed_at=now(),tenant_accepted_at=null,updated_at=now()
 where id=p_agreement_id;
 insert into public.user_notifications(user_id,property_id,title,body,category)
 values(v_agreement.tenant_id,v_agreement.property_id,'Rental agreement ready to review',
  'Your property owner has sent agreement '||v_agreement.agreement_number||' for your review.','agreement');
 insert into public.audit_events(actor_id,property_id,action,entity_type,entity_id,metadata)
 values(p_owner_id,v_agreement.property_id,'rental_agreement_sent','rental_agreement',p_agreement_id,jsonb_build_object('tenant_id',v_agreement.tenant_id));
 return true;
end;
$$;

create or replace function public.nook_accept_rental_agreement(p_agreement_id uuid,p_tenant_id uuid)
returns boolean language plpgsql security definer set search_path=''
as $$
declare v_agreement public.rental_agreements%rowtype;
begin
 if p_tenant_id<>(select auth.uid()) then raise exception 'Tenant identity mismatch' using errcode='42501'; end if;
 select * into v_agreement from public.rental_agreements where id=p_agreement_id for update;
 if not found or v_agreement.tenant_id<>p_tenant_id then
  raise exception 'Agreement not found for this tenant' using errcode='42501';
 end if;
 if v_agreement.status<>'pending_tenant' then
  raise exception 'Agreement is not awaiting tenant acceptance' using errcode='22023';
 end if;
 update public.rental_agreements set status='active',tenant_accepted_at=now(),updated_at=now()
 where id=p_agreement_id;
 insert into public.user_notifications(user_id,property_id,title,body,category)
 values(v_agreement.owner_id,v_agreement.property_id,'Tenant accepted rental agreement',
  'The tenant accepted agreement '||v_agreement.agreement_number||'.','agreement');
 insert into public.audit_events(actor_id,property_id,action,entity_type,entity_id,metadata)
 values(p_tenant_id,v_agreement.property_id,'rental_agreement_accepted','rental_agreement',p_agreement_id,jsonb_build_object('agreement_number',v_agreement.agreement_number));
 return true;
end;
$$;
revoke all on function public.nook_send_rental_agreement(uuid,uuid) from public,anon;
revoke all on function public.nook_accept_rental_agreement(uuid,uuid) from public,anon;
grant execute on function public.nook_send_rental_agreement(uuid,uuid) to authenticated;
grant execute on function public.nook_accept_rental_agreement(uuid,uuid) to authenticated;
