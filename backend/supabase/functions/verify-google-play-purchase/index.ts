import { createClient } from "npm:@supabase/supabase-js@2";

const PRODUCTS: Record<string, number> = {
  coins_5000: 5000,
  coins_15000: 15000,
  coins_50000: 50000,
  coins_150000: 150000,
};

const encoder = new TextEncoder();

function base64Url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/g, "");
}

function pemBytes(pem: string): Uint8Array {
  const encoded = pem.replace(/-----[^-]+-----/g, "").replace(/\s/g, "");
  return Uint8Array.from(atob(encoded), (character) => character.charCodeAt(0));
}

async function googleAccessToken(serviceAccount: { client_email: string; private_key: string }): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(encoder.encode(JSON.stringify({ alg: "RS256", typ: "JWT" })));
  const claims = base64Url(encoder.encode(JSON.stringify({
    iss: serviceAccount.client_email,
    scope: "https://www.googleapis.com/auth/androidpublisher",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  })));
  const signingInput = `${header}.${claims}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemBytes(serviceAccount.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = new Uint8Array(await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, encoder.encode(signingInput)));
  const assertion = `${signingInput}.${base64Url(signature)}`;
  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion }),
  });
  if (!response.ok) throw new Error("google_oauth_failed");
  return String((await response.json()).access_token ?? "");
}

function json(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });
}

Deno.serve(async (request) => {
  if (request.method !== "POST") return json(405, { verified: false, message: "method_not_allowed" });
  try {
    const body = await request.json();
    const packageName = String(body.package_name ?? "");
    const productId = String(body.product_id ?? "");
    const purchaseToken = String(body.purchase_token ?? "");
    const profileId = String(body.profile_id ?? "");
    const expectedPackage = Deno.env.get("ANDROID_PACKAGE_NAME") ?? "";
    if (packageName !== expectedPackage || !(productId in PRODUCTS) || purchaseToken.length < 20 || profileId.length < 16) {
      return json(400, { verified: false, message: "invalid_request" });
    }

    const tokenDigest = new Uint8Array(await crypto.subtle.digest("SHA-256", encoder.encode(purchaseToken)));
    const tokenHash = base64Url(tokenDigest);
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
      { auth: { persistSession: false } },
    );
    const existing = await supabase.from("play_purchase_grants")
      .select("profile_id,product_id,coins").eq("token_hash", tokenHash).maybeSingle();
    if (existing.data) {
      const ownerMatches = existing.data.profile_id === profileId && existing.data.product_id === productId;
      return json(ownerMatches ? 200 : 409, {
        verified: ownerMatches,
        product_id: productId,
        coins: ownerMatches ? existing.data.coins : 0,
        message: ownerMatches ? "already_verified" : "token_already_claimed",
      });
    }

    const serviceAccount = JSON.parse(Deno.env.get("GOOGLE_PLAY_SERVICE_ACCOUNT_JSON") ?? "{}");
    const accessToken = await googleAccessToken(serviceAccount);
    const purchaseUrl = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${encodeURIComponent(packageName)}/purchases/products/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(purchaseToken)}`;
    const playResponse = await fetch(purchaseUrl, { headers: { authorization: `Bearer ${accessToken}` } });
    if (!playResponse.ok) return json(403, { verified: false, message: "google_play_rejected" });
    const purchase = await playResponse.json();
    const profileMatches = !purchase.obfuscatedExternalProfileId || purchase.obfuscatedExternalProfileId === profileId;
    const purchased = Number(purchase.purchaseState) === 0 && Number(purchase.consumptionState) === 0;
    if (!purchased || !profileMatches || (purchase.productId && purchase.productId !== productId)) {
      return json(403, { verified: false, message: "purchase_not_eligible" });
    }

    const coins = PRODUCTS[productId];
    const inserted = await supabase.from("play_purchase_grants").insert({
      token_hash: tokenHash,
      profile_id: profileId,
      product_id: productId,
      coins,
      order_id: String(purchase.orderId ?? ""),
    });
    if (inserted.error) return json(409, { verified: false, message: "token_claim_conflict" });
    return json(200, { verified: true, product_id: productId, coins, message: "verified" });
  } catch (_error) {
    return json(500, { verified: false, message: "verification_unavailable" });
  }
});
