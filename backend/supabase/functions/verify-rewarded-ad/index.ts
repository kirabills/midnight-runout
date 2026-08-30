import { createClient } from "npm:@supabase/supabase-js@2";

function json(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });
}

Deno.serve(async (request) => {
  if (request.method !== "POST") return json(405, { verified: false, message: "method_not_allowed" });
  const body = await request.json();
  const eventId = String(body.event_id ?? "");
  const profileId = String(body.profile_id ?? "");
  if (!eventId || profileId.length < 16) return json(400, { verified: false, message: "invalid_request" });
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL") ?? "",
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
    { auth: { persistSession: false } },
  );
  const claimed = await supabase.rpc("claim_admob_reward", {
    p_event_id: eventId,
    p_profile_id: profileId,
  });
  if (claimed.error || !claimed.data || claimed.data.length !== 1) {
    return json(403, { verified: false, message: "ssv_reward_not_confirmed_or_already_claimed" });
  }
  return json(200, { verified: true, coins: Number(claimed.data[0].coins), message: "verified" });
});
