import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json=(status:number,body:Record<string,unknown>)=>
  new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json"}});
const isText=(v:unknown,max=500)=>typeof v==="string"&&v.trim().length>0&&v.trim().length<=max;
const categories=["electrician","plumber","carpenter","cleaning","painting","ac_repair","appliance_repair","general_maintenance"];

Deno.serve(async(req:Request)=>{
  if(req.method==="OPTIONS")return new Response("ok",{headers:cors});
  if(req.method!=="POST")return json(405,{error:"Method not allowed"});
  const url=Deno.env.get("SUPABASE_URL");
  const anon=Deno.env.get("SUPABASE_ANON_KEY");
  const service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const authorization=req.headers.get("Authorization");
  if(!url||!anon||!service||!authorization)return json(401,{error:"Sign in to continue"});
  const userClient=createClient(url,anon,{global:{headers:{Authorization:authorization}},auth:{persistSession:false,autoRefreshToken:false}});
  const {data:authData,error:authError}=await userClient.auth.getUser();
  if(authError||!authData.user)return json(401,{error:"Your session has expired"});
  const userId=authData.user.id;
  const db=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
  let body:Record<string,unknown>;
  try{body=await req.json();}catch{return json(400,{error:"Invalid request body"});}
  const action=body.action;

  if(action==="submit_listing"){
    const propertyId=typeof body.property_id==="string"?body.property_id:"";
    const {data:property}=await db.from("properties").select("id,owner_id,status")
      .eq("id",propertyId).maybeSingle();
    if(!property||property.owner_id!==userId)return json(403,{error:"This property does not belong to your account"});
    if(["suspended","rejected"].includes(property.status))return json(409,{error:"Resolve the moderation status before resubmitting"});
    const details={
      property_id:propertyId,
      description:typeof body.description==="string"?body.description.trim().slice(0,3000):"",
      furnished_status:["unfurnished","semi_furnished","fully_furnished"].includes(String(body.furnished_status))
        ?body.furnished_status:"unspecified",
      bedrooms:body.bedrooms==null?null:Number(body.bedrooms),
      bathrooms:body.bathrooms==null?null:Number(body.bathrooms),
      area_sqft:body.area_sqft==null?null:Number(body.area_sqft),
      amenities:Array.isArray(body.amenities)?body.amenities.filter(x=>typeof x==="string").slice(0,40):[],
      media_urls:Array.isArray(body.media_urls)?body.media_urls.filter(x=>typeof x==="string"&&/^https:\/\//.test(x)).slice(0,20):[],
      video_urls:Array.isArray(body.video_urls)?body.video_urls.filter(x=>typeof x==="string"&&/^https:\/\//.test(x)).slice(0,5):[],
      available_from:typeof body.available_from==="string"?body.available_from:null,
      security_deposit:Number(body.security_deposit??0),
      updated_at:new Date().toISOString(),
    };
    if((details.bedrooms!==null&&(!Number.isInteger(details.bedrooms)||details.bedrooms<0||details.bedrooms>30))||
       (details.bathrooms!==null&&(!Number.isInteger(details.bathrooms)||details.bathrooms<0||details.bathrooms>30))||
       (details.area_sqft!==null&&(!Number.isFinite(details.area_sqft)||details.area_sqft<=0))||
       !Number.isFinite(details.security_deposit)||details.security_deposit<0){
      return json(400,{error:"Check your room, area and deposit details"});
    }
    const {error:detailError}=await db.from("property_listing_details").upsert(details);
    if(detailError)return json(500,{error:"Listing details could not be saved"});
    const {error:propertyError}=await db.from("properties").update({
      status:"pending_review",listing_submitted_at:new Date().toISOString(),
    }).eq("id",propertyId);
    if(propertyError)return json(500,{error:"Listing was saved but could not be submitted for review"});
    await db.from("audit_events").insert({
      actor_id:userId,property_id:propertyId,action:"listing_submitted",
      entity_type:"property",entity_id:propertyId,metadata:{},
    });
    return json(200,{status:"pending_review",message:"Listing submitted for NOOK review."});
  }

  if(action==="create_enquiry"||action==="request_visit"){
    const propertyId=typeof body.property_id==="string"?body.property_id:"";
    const message=typeof body.message==="string"?body.message.trim().slice(0,1000):"";
    const {data:property}=await db.from("properties").select("id,owner_id,status")
      .eq("id",propertyId).maybeSingle();
    if(!property||property.status!=="published")return json(404,{error:"This listing is no longer available"});
    if(property.owner_id===userId)return json(400,{error:"You cannot send an enquiry to your own listing"});
    if(action==="create_enquiry"){
      const {data:record,error}=await db.from("property_enquiries").insert({
        property_id:propertyId,requester_id:userId,owner_id:property.owner_id,
        message,preferred_contact:["email","phone","in_app"].includes(String(body.preferred_contact))
          ?body.preferred_contact:"in_app",
      }).select("id,status,created_at").single();
      if(error)return json(409,{error:"Enquiry could not be submitted. You may already have an open enquiry."});
      return json(201,{enquiry:record});
    }
    const requestedAt=typeof body.requested_at==="string"?new Date(body.requested_at):new Date("invalid");
    if(Number.isNaN(requestedAt.getTime())||requestedAt.getTime()<Date.now()+60*60*1000||
       requestedAt.getTime()>Date.now()+60*24*60*60*1000){
      return json(400,{error:"Choose a visit time at least one hour and within 60 days from now"});
    }
    const {data:record,error}=await db.from("property_visit_requests").insert({
      property_id:propertyId,requester_id:userId,owner_id:property.owner_id,
      requested_at:requestedAt.toISOString(),message,
    }).select("id,status,requested_at").single();
    if(error)return json(500,{error:"Visit request could not be submitted"});
    return json(201,{visit:record});
  }

  if(action==="create_provider"){
    if(!isText(body.business_name,120)||!isText(body.city,100)||!isText(body.phone,30)){
      return json(400,{error:"Enter your business name, city and contact number"});
    }
    const {data:provider,error}=await db.from("service_providers").upsert({
      user_id:userId,business_name:String(body.business_name).trim(),
      biography:typeof body.biography==="string"?body.biography.trim().slice(0,1500):"",
      phone:String(body.phone).trim(),
      email:typeof body.email==="string"?body.email.trim().slice(0,180):authData.user.email,
      city:String(body.city).trim(),
      service_areas:Array.isArray(body.service_areas)?body.service_areas.filter(x=>typeof x==="string").slice(0,20):[],
    },{onConflict:"user_id"}).select("id,business_name,verification_status,status").single();
    if(error||!provider)return json(500,{error:"Provider profile could not be saved"});
    return json(200,{provider,message:"Provider verification is pending. The listing will become public only after NOOK review."});
  }

  if(action==="create_service"){
    if(!isText(body.name,120)||!categories.includes(String(body.category))||!isText(body.description,1000)){
      return json(400,{error:"Enter a service name, category and description"});
    }
    const price=Number(body.base_price??0);
    if(!Number.isFinite(price)||price<0||price>10000000)return json(400,{error:"Enter a valid starting price"});
    const {data:provider}=await db.from("service_providers").select("id,verification_status")
      .eq("user_id",userId).maybeSingle();
    if(!provider)return json(409,{error:"Create your provider profile first"});
    const {data:serviceRecord,error}=await db.from("service_catalog").insert({
      provider_id:provider.id,name:String(body.name).trim(),category:body.category,
      description:String(body.description).trim(),base_price:price,
      pricing_unit:["per_visit","per_hour","per_item","quote"].includes(String(body.pricing_unit))
        ?body.pricing_unit:"per_visit",
      is_active:true,
    }).select("id,name,category,base_price,pricing_unit").single();
    if(error||!serviceRecord)return json(500,{error:"Service could not be saved"});
    return json(201,{service:serviceRecord,verification_status:provider.verification_status});
  }

  if(action==="book_service"){
    const serviceId=typeof body.service_id==="string"?body.service_id:"";
    const {data:serviceRecord}=await db.from("service_catalog")
      .select("id,provider_id,name,service_providers!inner(id,verification_status,status)")
      .eq("id",serviceId).eq("is_active",true).maybeSingle();
    if(!serviceRecord)return json(404,{error:"Service is no longer available"});
    const provider=Array.isArray(serviceRecord.service_providers)
      ?serviceRecord.service_providers[0]:serviceRecord.service_providers;
    if(!provider||provider.verification_status!=="verified"||provider.status!=="active"){
      return json(409,{error:"This provider has not completed NOOK verification"});
    }
    if(!isText(body.service_address,300)||!isText(body.issue_detail,2000)){
      return json(400,{error:"Enter the service address and describe the issue"});
    }
    const when=typeof body.requested_at==="string"?new Date(body.requested_at):new Date();
    if(Number.isNaN(when.getTime())||when.getTime()<Date.now()+60*60*1000||
       when.getTime()>Date.now()+90*24*60*60*1000){
      return json(400,{error:"Choose a booking time from one hour to 90 days ahead"});
    }
    const {data:booking,error}=await db.from("service_bookings").insert({
      service_id:serviceRecord.id,provider_id:serviceRecord.provider_id,
      requester_id:userId,property_id:typeof body.property_id==="string"?body.property_id:null,
      service_address:String(body.service_address).trim(),
      issue_detail:String(body.issue_detail).trim(),
      requested_at:when.toISOString(),
    }).select("id,status,requested_at").single();
    if(error||!booking)return json(500,{error:"Service booking could not be created"});
    return json(201,{booking});
  }

  if(action==="update_booking"){
    const bookingId=typeof body.booking_id==="string"?body.booking_id:"";
    const status=String(body.status??"");
    const note=typeof body.note==="string"?body.note.trim().slice(0,1000):"";
    const {data:booking}=await db.from("service_bookings")
      .select("id,provider_id,requester_id,status")
      .eq("id",bookingId).maybeSingle();
    if(!booking)return json(404,{error:"Booking not found"});
    const {data:provider}=await db.from("service_providers").select("user_id")
      .eq("id",booking.provider_id).maybeSingle();
    const isRequester=booking.requester_id===userId;
    const isProvider=provider?.user_id===userId;
    if(!isRequester&&!isProvider)return json(403,{error:"You are not part of this booking"});
    if(isRequester){
      if(status!=="cancelled"||!["requested","accepted","scheduled"].includes(booking.status)){
        return json(403,{error:"Requester can cancel only before work starts"});
      }
    }else if(!["accepted","scheduled","in_progress","completed","rejected"].includes(status)){
      return json(400,{error:"Invalid provider status transition"});
    }
    const update:Record<string,unknown>={status,updated_at:new Date().toISOString()};
    if(isRequester)update.requester_note=note;else update.provider_note=note;
    if(body.quoted_amount!==undefined&&!isRequester){
      const amount=Number(body.quoted_amount);
      if(!Number.isFinite(amount)||amount<0)return json(400,{error:"Invalid quote amount"});
      update.quoted_amount=amount;
    }
    const {data:result,error}=await db.from("service_bookings").update(update)
      .eq("id",bookingId).select("id,status,updated_at").single();
    if(error||!result)return json(409,{error:"Booking could not be updated"});
    return json(200,{booking:result});
  }

  return json(400,{error:"Unknown marketplace action"});
});
