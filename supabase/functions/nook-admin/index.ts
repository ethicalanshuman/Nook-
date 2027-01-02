import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"};
const json=(status:number,body:Record<string,unknown>)=>new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json"}});
Deno.serve(async(req:Request)=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors});
 if(req.method!=="POST")return json(405,{error:"Method not allowed"});
 const url=Deno.env.get("SUPABASE_URL"),anon=Deno.env.get("SUPABASE_ANON_KEY"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 const authHeader=req.headers.get("Authorization");
 if(!url||!anon||!service||!authHeader)return json(401,{error:"Sign in is required"});
 const auth=createClient(url,anon,{global:{headers:{Authorization:authHeader}},auth:{persistSession:false,autoRefreshToken:false}});
 const {data:authData,error:authError}=await auth.auth.getUser();
 if(authError||!authData.user)return json(401,{error:"Session is invalid"});
 const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
 const userId=authData.user.id;
 const {data:roleRows,error:roleError}=await admin.from("user_roles").select("role").eq("user_id",userId);
 if(roleError||!(roleRows??[]).some((r:{role:string})=>r.role==="admin"))return json(403,{error:"NOOK company admin access is required"});
 let body:Record<string,unknown>;
 try{body=await req.json();}catch{return json(400,{error:"Invalid request body"});}
 const action=body.action;

 if(action==="overview"){
   const [users,properties,pendingListings,pendingProviders,bookings,requests]=await Promise.all([
     admin.from("profiles").select("*",{count:"exact",head:true}),
     admin.from("properties").select("*",{count:"exact",head:true}),
     admin.from("properties").select("*",{count:"exact",head:true}).eq("status","pending_review"),
     admin.from("service_providers").select("*",{count:"exact",head:true}).eq("verification_status","pending"),
     admin.from("service_bookings").select("*",{count:"exact",head:true}),
     admin.from("property_join_requests").select("*",{count:"exact",head:true}).eq("status","pending"),
   ]);
   return json(200,{metrics:{
     users:users.count??0,properties:properties.count??0,
     pending_listings:pendingListings.count??0,pending_providers:pendingProviders.count??0,
     service_bookings:bookings.count??0,pending_join_requests:requests.count??0,
   }});
 }

 if(action==="list_queues"){
   const [properties,providers,users,bookings]=await Promise.all([
     admin.from("properties").select("id,name,mode,category,address,status,created_at,owner_id")
       .in("status",["pending_review","published","rejected","suspended"]).order("created_at",{ascending:false}).limit(100),
     admin.from("service_providers").select("id,user_id,business_name,biography,phone,email,city,verification_status,status,created_at")
       .order("created_at",{ascending:false}).limit(100),
     admin.from("profiles").select("id,display_name,email,phone,workspace_type,created_at")
       .order("created_at",{ascending:false}).limit(100),
     admin.from("service_bookings").select("id,requester_id,provider_id,status,requested_at,service_address,issue_detail,created_at")
       .order("created_at",{ascending:false}).limit(100),
   ]);
   if(properties.error||providers.error||users.error||bookings.error)return json(500,{error:"Admin queues could not be loaded"});
   return json(200,{properties:properties.data??[],providers:providers.data??[],users:users.data??[],bookings:bookings.data??[]});
 }

 if(action==="moderate_listing"){
   const id=typeof body.property_id==="string"?body.property_id:"";
   const status=String(body.status??"");
   if(!id||!["published","rejected","suspended"].includes(status))return json(400,{error:"Invalid property moderation request"});
   const {data:property,error}=await admin.from("properties").update({status})
     .eq("id",id).select("id,owner_id,name,status").single();
   if(error||!property)return json(404,{error:"Property could not be moderated"});
   await admin.from("audit_events").insert({actor_id:userId,property_id:id,
     action:"property_"+status,entity_type:"property",entity_id:id,metadata:{}});
   return json(200,{property});
 }

 if(action==="moderate_provider"){
   const id=typeof body.provider_id==="string"?body.provider_id:"";
   const status=String(body.status??"");
   if(!id||!["verified","rejected","suspended"].includes(status))return json(400,{error:"Invalid provider moderation request"});
   const {data:provider,error}=await admin.from("service_providers").update({
     verification_status:status,status:status==="suspended"?"inactive":"active",
     updated_at:new Date().toISOString(),
   }).eq("id",id).select("id,business_name,verification_status,status").single();
   if(error||!provider)return json(404,{error:"Provider could not be updated"});
   return json(200,{provider});
 }


 if(action==="subscription_queue"){
  const [plans,requests,subscriptions,invoices]=await Promise.all([
   admin.from("subscription_plans").select("id,workspace_type,name,description,monthly_price,yearly_price,max_units,max_staff,is_active,sort_order").order("workspace_type").order("sort_order"),
   admin.from("subscription_requests").select("id,property_id,owner_id,plan_id,billing_cycle,status,owner_note,admin_note,created_at").order("created_at",{ascending:false}).limit(100),
   admin.from("workspace_subscriptions").select("id,property_id,owner_id,plan_id,plan_name_snapshot,workspace_type,billing_cycle,price_snapshot,status,starts_at,renews_at,created_at").order("created_at",{ascending:false}).limit(100),
   admin.from("subscription_invoices").select("id,subscription_id,invoice_number,amount,status,issued_at,due_at,paid_at").order("issued_at",{ascending:false}).limit(100),
  ]);
  if(plans.error||requests.error||subscriptions.error||invoices.error)return json(500,{error:"Subscription administration data could not be loaded"});
  return json(200,{plans:plans.data??[],requests:requests.data??[],subscriptions:subscriptions.data??[],invoices:invoices.data??[]});
 }

 if(action==="save_plan"){
  const workspace=String(body.workspace_type??"");
  const name=typeof body.name==="string"?body.name.trim():"";
  const monthly=Number(body.monthly_price??0),yearly=Number(body.yearly_price??0);
  const maxUnits=body.max_units==null?null:Number(body.max_units);
  const maxStaff=body.max_staff==null?null:Number(body.max_staff);
  if(!["residential","hostel"].includes(workspace)||!name||name.length>100||
     !Number.isFinite(monthly)||monthly<0||!Number.isFinite(yearly)||yearly<0||
     (maxUnits!==null&&(!Number.isInteger(maxUnits)||maxUnits<1))||
     (maxStaff!==null&&(!Number.isInteger(maxStaff)||maxStaff<0))){
   return json(400,{error:"Check the workspace, plan name, prices and limits"});
  }
  const payload={
   workspace_type:workspace,name,description:typeof body.description==="string"?body.description.trim().slice(0,1000):"",
   monthly_price:monthly,yearly_price:yearly,currency:"INR",
   max_units:maxUnits,max_staff:maxStaff,
   features:body.features&&typeof body.features==="object"&&!Array.isArray(body.features)?body.features:{},
   is_active:body.is_active!==false,sort_order:Number.isInteger(body.sort_order)?body.sort_order:0,
   updated_at:new Date().toISOString(),
  };
  const planId=typeof body.plan_id==="string"?body.plan_id:"";
  const query=planId
   ?admin.from("subscription_plans").update(payload).eq("id",planId)
   :admin.from("subscription_plans").insert(payload);
  const {data:plan,error}=await query.select().single();
  if(error||!plan)return json(500,{error:"Subscription plan could not be saved"});
  return json(200,{plan});
 }

 if(action==="review_subscription_request"){
  const requestId=typeof body.request_id==="string"?body.request_id:"";
  const decision=String(body.decision??"");
  if(!requestId||!["approve","reject"].includes(decision))return json(400,{error:"Invalid request decision"});
  const {data:request}=await admin.from("subscription_requests")
   .select("id,property_id,owner_id,plan_id,billing_cycle,status")
   .eq("id",requestId).maybeSingle();
  if(!request||request.status!=="pending")return json(404,{error:"Pending subscription request not found"});
  const {data:plan}=await admin.from("subscription_plans").select("id,name,monthly_price,yearly_price,currency,workspace_type")
   .eq("id",request.plan_id).maybeSingle();
  if(!plan)return json(404,{error:"Subscription plan no longer exists"});
  if(decision==="reject"){
   const {error}=await admin.from("subscription_requests").update({
    status:"rejected",admin_note:typeof body.note==="string"?body.note.trim().slice(0,1000):"",
    reviewed_by:userId,reviewed_at:new Date().toISOString(),updated_at:new Date().toISOString(),
   }).eq("id",requestId);
   if(error)return json(500,{error:"Request could not be rejected"});
   return json(200,{status:"rejected"});
  }
  const {data:existing}=await admin.from("workspace_subscriptions").select("id")
   .eq("property_id",request.property_id).in("status",["pending_payment","active","past_due"]).maybeSingle();
  if(existing)return json(409,{error:"This property already has a pending or active subscription"});
  const price=request.billing_cycle==="yearly"?Number(plan.yearly_price):Number(plan.monthly_price);
  const {data:subscription,error:subError}=await admin.from("workspace_subscriptions").insert({
   property_id:request.property_id,owner_id:request.owner_id,plan_id:plan.id,
   plan_name_snapshot:plan.name,workspace_type:plan.workspace_type,
   billing_cycle:request.billing_cycle,price_snapshot:price,currency:plan.currency,
   status:"pending_payment",
  }).select("id").single();
  if(subError||!subscription)return json(409,{error:"Subscription could not be prepared"});
  const invoiceNumber="NOOK-"+new Date().toISOString().slice(0,10).replaceAll("-","")+"-"+subscription.id.slice(0,8).toUpperCase();
  const {data:invoice,error:invoiceError}=await admin.from("subscription_invoices").insert({
   subscription_id:subscription.id,invoice_number:invoiceNumber,amount:price,currency:plan.currency,
   status:"issued",due_at:new Date(Date.now()+7*24*60*60*1000).toISOString(),
  }).select("id,invoice_number,amount,status").single();
  if(invoiceError||!invoice){
   await admin.from("workspace_subscriptions").delete().eq("id",subscription.id);
   return json(500,{error:"Subscription invoice could not be issued"});
  }
  await admin.from("subscription_requests").update({
   status:"approved",admin_note:typeof body.note==="string"?body.note.trim().slice(0,1000):"",
   reviewed_by:userId,reviewed_at:new Date().toISOString(),updated_at:new Date().toISOString(),
  }).eq("id",requestId);
  return json(200,{status:"approved_pending_payment",subscription,invoice});
 }

 if(action==="record_subscription_payment"){
  const invoiceId=typeof body.invoice_id==="string"?body.invoice_id:"";
  const method=String(body.payment_method??"");
  const reference=typeof body.payment_reference==="string"?body.payment_reference.trim():"";
  if(!invoiceId||!["bank_transfer","upi_manual","cash","other_manual"].includes(method)||!reference){
   return json(400,{error:"Provide an invoice, manual payment method and payment reference"});
  }
  const {data:invoice}=await admin.from("subscription_invoices")
   .select("id,subscription_id,amount,status").eq("id",invoiceId).maybeSingle();
  if(!invoice||invoice.status!=="issued")return json(404,{error:"Issued invoice not found"});
  const {data:sub}=await admin.from("workspace_subscriptions")
   .select("id,property_id,billing_cycle,status").eq("id",invoice.subscription_id).maybeSingle();
  if(!sub||sub.status!=="pending_payment")return json(409,{error:"Subscription is not awaiting payment"});
  const now=new Date(),renewal=new Date(now);
  if(sub.billing_cycle==="yearly")renewal.setFullYear(renewal.getFullYear()+1);
  else renewal.setMonth(renewal.getMonth()+1);
  const {error:invoiceUpdate}=await admin.from("subscription_invoices").update({
   status:"paid",paid_at:now.toISOString(),payment_method:method,
   payment_reference:reference,recorded_by:userId,
  }).eq("id",invoiceId);
  if(invoiceUpdate)return json(500,{error:"Invoice could not be marked paid"});
  const {error:subUpdate}=await admin.from("workspace_subscriptions").update({
   status:"active",starts_at:now.toISOString(),renews_at:renewal.toISOString(),updated_at:now.toISOString(),
  }).eq("id",sub.id);
  if(subUpdate)return json(500,{error:"Payment recorded but subscription activation failed. Contact NOOK support."});
  await admin.from("audit_events").insert({
   actor_id:userId,property_id:sub.property_id,action:"subscription_manual_payment_recorded",
   entity_type:"subscription_invoice",entity_id:invoiceId,
   metadata:{payment_method:method,payment_reference:reference,amount:invoice.amount},
  });
  return json(200,{status:"active",renews_at:renewal.toISOString()});
 }

 return json(400,{error:"Unknown admin action"});
});
