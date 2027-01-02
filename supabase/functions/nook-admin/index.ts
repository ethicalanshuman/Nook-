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

 return json(400,{error:"Unknown admin action"});
});
