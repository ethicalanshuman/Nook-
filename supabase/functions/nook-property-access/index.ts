import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } });
const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

async function hashCode(value: string): Promise<string> {
  const bytes = new TextEncoder().encode(value.trim().toUpperCase());
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return Array.from(new Uint8Array(digest)).map((b) => b.toString(16).padStart(2, "0")).join("");
}
function makeCode(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(10));
  return Array.from(bytes, (b) => alphabet[b % alphabet.length]).join("");
}
function isText(value: unknown, max: number): value is string {
  return typeof value === "string" && value.trim().length > 0 && value.trim().length <= max;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { error: "Method not allowed" });

  const url = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const authHeader = req.headers.get("Authorization");
  if (!url || !anonKey || !serviceKey || !authHeader) return json(401, { error: "Authentication is required" });

  const auth = createClient(url, anonKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: authData, error: authError } = await auth.auth.getUser();
  if (authError || !authData.user) return json(401, { error: "Invalid or expired session" });

  const db = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
  const userId = authData.user.id;
  const { data: rows, error: roleError } = await db.from("user_roles").select("role").eq("user_id", userId);
  if (roleError) return json(500, { error: "Could not verify account permissions" });
  const roles = new Set((rows ?? []).map((r: { role: string }) => r.role));

  let body: Record<string, unknown>;
  try { body = await req.json(); } catch { return json(400, { error: "Invalid request body" }); }

  if (body.action === "create_property") {
    if (!roles.has("owner")) return json(403, { error: "Owner account required" });
    const name = typeof body.name === "string" ? body.name.trim() : "";
    const city = typeof body.city === "string" ? body.city.trim() : "";
    const address = typeof body.address === "string" ? body.address.trim() : "";
    const category = typeof body.category === "string" ? body.category.trim() : "";
    const mode = body.mode === "hostel_pg" ? "hostel_pg" : body.mode === "normal_rental" ? "normal_rental" : null;
    const rent = Number(body.monthly_fee ?? 0);
    if (!isText(name, 120) || !isText(city, 100) || !isText(address, 240) ||
        !isText(category, 60) || !mode || !Number.isFinite(rent) || rent < 0 || rent > 10000000) {
      return json(400, { error: "Please provide valid property details" });
    }
    const roomCount = mode === "hostel_pg" ? Number(body.room_count) : 1;
    const bedCount = mode === "hostel_pg" ? Number(body.bed_count) : 0;
    if (!Number.isInteger(roomCount) || roomCount < 1 || roomCount > 100 ||
        !Number.isInteger(bedCount) || bedCount < 0 || bedCount > 1000 ||
        (mode === "hostel_pg" && (bedCount < 1 || bedCount < roomCount))) {
      return json(400, { error: "Please provide valid room and bed counts" });
    }

    const joinCode = makeCode();
    const codeHash = await hashCode(joinCode);
    const { data: property, error: propertyError } = await db.from("properties").insert({
      owner_id: userId, name, mode, category,
      address: { city, line1: address },
      building_code_hash: codeHash, status: "draft",
    }).select("id,name,mode").single();
    if (propertyError || !property) return json(500, { error: "Property could not be created" });

    try {
      if (mode === "hostel_pg") {
        const roomRows = Array.from({ length: roomCount }, (_, i) => ({
          property_id: property.id, label: "Room " + (i + 1), unit_type: "room",
          capacity: Math.floor(bedCount / roomCount) + (i < bedCount % roomCount ? 1 : 0),
          base_rent: rent, is_active: true,
        }));
        const { data: rooms, error: roomError } = await db.from("units").insert(roomRows).select("id,label,capacity");
        if (roomError || !rooms) throw new Error("Room inventory failed");
        const beds: Record<string, unknown>[] = [];
        for (const room of rooms) {
          for (let i = 0; i < Number(room.capacity); i++) {
            beds.push({ property_id: property.id, room_unit_id: room.id,
              label: "Bed " + (i + 1), status: "vacant", monthly_fee: rent });
          }
        }
        const { error: bedError } = await db.from("hostel_beds").insert(beds);
        if (bedError) throw new Error("Bed inventory failed");
        const { error: settingsError } = await db.from("hostel_settings").upsert({
          property_id: property.id, mess_enabled: false, mess_billing_mode: "disabled",
        });
        if (settingsError) throw new Error("Hostel settings failed");
      } else {
        const { error: unitError } = await db.from("units").insert({
          property_id: property.id, label: category, unit_type: category.toLowerCase(),
          capacity: 1, base_rent: rent, is_active: true,
        });
        if (unitError) throw new Error("Property unit failed");
      }
    } catch (_) {
      await db.from("properties").delete().eq("id", property.id);
      return json(500, { error: "Property inventory could not be created; partial property was rolled back." });
    }

    await db.from("audit_events").insert({
      actor_id: userId, property_id: property.id, action: "property_created",
      entity_type: "property", entity_id: property.id, metadata: { mode, category },
    });
    return json(201, {
      property: { id: property.id, name: property.name, mode: property.mode },
      building_code: joinCode, message: "Save this joining code. It is shown only once.",
    });
  }

  if (body.action === "join_property") {
    if (!roles.has("tenant")) return json(403, { error: "Tenant account required" });
    const code = typeof body.building_code === "string" ? body.building_code.trim().toUpperCase() : "";
    if (!/^[A-HJ-NP-Z2-9]{10}$/.test(code)) return json(400, { error: "Enter the 10-character joining code shared by the owner" });
    const codeHash = await hashCode(code);
    const { data: property, error: propertyError } = await db.from("properties")
      .select("id,name,mode,status").eq("building_code_hash", codeHash).maybeSingle();
    if (propertyError || !property || ["rejected", "suspended"].includes(property.status)) {
      return json(404, { error: "Joining code is invalid or no longer active" });
    }
    const { data: member } = await db.from("memberships").select("id")
      .eq("property_id", property.id).eq("user_id", userId)
      .in("status", ["invited", "pending", "active"]).maybeSingle();
    if (member) return json(409, { error: "You already have a request or membership for this property" });

    const { data: request, error } = await db.from("property_join_requests").upsert({
      property_id: property.id, tenant_id: userId, requested_message:
        typeof body.message === "string" ? body.message.trim().slice(0, 500) : "",
      status: "pending", reviewed_by: null, reviewed_at: null, updated_at: new Date().toISOString(),
    }, { onConflict: "property_id,tenant_id" }).select("id,status").single();
    if (error || !request) return json(500, { error: "Your join request could not be submitted" });
    return json(201, { request, property: { name: property.name, mode: property.mode },
      message: "Request sent to the property owner for approval." });
  }

  if (body.action === "list_join_requests") {
    if (!roles.has("owner")) return json(403, { error: "Owner account required" });
    const propertyId = typeof body.property_id === "string" ? body.property_id : "";
    const { data: property } = await db.from("properties")
      .select("id,owner_id,mode").eq("id", propertyId).maybeSingle();
    if (!property || property.owner_id !== userId) return json(403, { error: "You do not own this property" });

    const { data: requests, error: requestError } = await db.from("property_join_requests")
      .select("id,tenant_id,status,requested_message,created_at")
      .eq("property_id", propertyId).order("created_at", { ascending: false });
    if (requestError) return json(500, { error: "Join requests could not be loaded" });

    const ids = (requests ?? []).map((r: { tenant_id: string }) => r.tenant_id);
    const { data: profiles } = ids.length
      ? await db.from("profiles").select("id,display_name,phone,email").in("id", ids)
      : { data: [] };
    const byId = new Map((profiles ?? []).map((p: Record<string, unknown>) => [p.id, p]));

    const { data: units } = await db.from("units").select("id,label,unit_type,capacity,base_rent")
      .eq("property_id", propertyId).eq("is_active", true).order("created_at");
    const { data: beds } = property.mode === "hostel_pg"
      ? await db.from("hostel_beds").select("id,room_unit_id,label,monthly_fee,status")
          .eq("property_id", propertyId).eq("is_active", true).eq("status", "vacant")
      : { data: [] };

    return json(200, {
      requests: (requests ?? []).map((r: Record<string, unknown>) => ({
        id: r.id, status: r.status, message: r.requested_message, created_at: r.created_at,
        tenant: byId.get(r.tenant_id) ?? { display_name: "Tenant", phone: "", email: "" },
      })),
      units: units ?? [],
      available_beds: beds ?? [],
      mode: property.mode,
    });
  }

  if (body.action === "decide_join_request") {
    if (!roles.has("owner")) return json(403, { error: "Owner account required" });
    const requestId = typeof body.request_id === "string" ? body.request_id : "";
    const decision = body.decision;
    if (!requestId || !["approve", "reject"].includes(String(decision))) {
      return json(400, { error: "A request and decision are required" });
    }
    const { data: request } = await db.from("property_join_requests")
      .select("id,property_id,tenant_id,status").eq("id", requestId).maybeSingle();
    if (!request) return json(404, { error: "Join request not found" });
    const { data: property } = await db.from("properties")
      .select("id,owner_id,mode").eq("id", request.property_id).maybeSingle();
    if (!property || property.owner_id !== userId) return json(403, { error: "You do not own this property" });
    if (request.status !== "pending") return json(409, { error: "This request has already been reviewed" });

    if (decision === "reject") {
      const { error } = await db.from("property_join_requests")
        .update({ status: "rejected", reviewed_by: userId, reviewed_at: new Date().toISOString() })
        .eq("id", requestId).eq("status", "pending");
      if (error) return json(409, { error: "Request could not be updated" });
      return json(200, { status: "rejected" });
    }

    const unitId = typeof body.unit_id === "string" ? body.unit_id : null;
    const bedId = typeof body.bed_id === "string" ? body.bed_id : null;
    const rent = Number(body.rent_amount ?? 0);
    const deposit = Number(body.security_deposit ?? 0);
    if (!Number.isFinite(rent) || rent < 0 || !Number.isFinite(deposit) || deposit < 0) {
      return json(400, { error: "Rent and deposit must be valid non-negative amounts" });
    }
    if (property.mode === "hostel_pg" && (!unitId || !bedId)) {
      return json(400, { error: "Choose an available room and bed before approving a hostel resident" });
    }
    if (unitId) {
      const { data: unit } = await db.from("units").select("id")
        .eq("id", unitId).eq("property_id", property.id).maybeSingle();
      if (!unit) return json(400, { error: "Selected unit does not belong to this property" });
    }
    if (bedId) {
      const { data: bed } = await db.from("hostel_beds").select("id,room_unit_id")
        .eq("id", bedId).eq("property_id", property.id).maybeSingle();
      if (!bed || bed.room_unit_id !== unitId) return json(400, { error: "Selected bed does not belong to the selected room" });
    }
    const { data: membershipId, error } = await db.rpc("nook_approve_join_request", {
      p_request_id: requestId, p_owner_id: userId, p_unit_id: unitId,
      p_bed_id: bedId, p_rent_amount: rent, p_security_deposit: deposit,
    });
    if (error || !membershipId) return json(409, { error: error?.message ?? "Approval could not be completed" });
    return json(200, { status: "approved", membership_id: membershipId });
  }

  return json(400, { error: "Unknown action" });
});
