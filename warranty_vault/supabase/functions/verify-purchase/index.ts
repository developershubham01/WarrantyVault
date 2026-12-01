// deno-lint-ignore-file no-explicit-any
// WarrantyVault · Edge Function: verify-purchase
//
// Server-side receipt verification for Google Play Billing and Apple IAP
// (docs/10: "verify purchases server-side", "keep entitlements
// server-authoritative"). The Flutter app NEVER contains these secrets.
//
// Secrets (set via `supabase secrets set`):
//   GOOGLE_SERVICE_ACCOUNT_JSON  — full service-account JSON with the
//                                  "Android Publisher" scope enabled
//   APPSTORE_SHARED_SECRET       — App Store receipt verification secret
//   SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY — auto-injected
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);

const ACTIVE_STATES = ["active", "in_grace_period", "in_grace"];

interface VerifyRequest {
  platform: "android" | "ios";
  product_id: string;
  purchase_token: string; // Play: purchaseToken · App Store: transaction receipt
  account_id: string;     // Supabase user id (must match the JWT sub)
}

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: cors });
  }

  try {
    // 1) Authenticate the caller via their Supabase JWT.
    const authHeader = req.headers.get("Authorization") ?? "";
    const token = authHeader.replace("Bearer ", "");
    const { data: userData, error: userError } = await supabase.auth.getUser(token);
    if (userError || !userData?.user) {
      return json({ error: "unauthorized" }, 401, cors);
    }
    const user = userData.user;

    const body: VerifyRequest = await req.json();

    // The JWT subject is the only identity we trust (docs/09).
    if (body.account_id && body.account_id !== user.id) {
      return json({ error: "account_mismatch" }, 403, cors);
    }

    const entitled =
      body.platform === "android"
        ? await verifyAndroid(body, user.id)
        : await verifyApple(body, user.id);

    return json({ entitled }, 200, cors);
  } catch (e) {
    console.error("verify-purchase failed", e);
    return json({ error: "verification_failed" }, 500, cors);
  }
});

async function verifyAndroid(body: VerifyRequest, userId: string): Promise<boolean> {
  const saJson = Deno.env.get("GOOGLE_SERVICE_ACCOUNT_JSON");
  if (!saJson) {
    console.warn("GOOGLE_SERVICE_ACCOUNT_JSON missing — cannot verify");
    return false;
  }
  const sa = JSON.parse(saJson);
  const accessToken = await getGoogleAccessToken(sa);

  // product_id format: wv_plus_monthly → subs entry in Play Console.
  const packageName = Deno.env.get("ANDROID_PACKAGE_NAME") ?? "app.warrantyvault.warranty_vault";
  const url =
    "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/" +
    `${packageName}/purchases/subscriptionsv2/tokens/${encodeURIComponent(body.purchase_token)}`;

  const res = await fetch(url, {
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  if (!res.ok) {
    console.error("Play verification HTTP", res.status, await res.text());
    return false;
  }
  const data: any = await res.json();

  const state = data?.subscriptionState; // e.g. SUBSCRIPTION_STATE_ACTIVE
  const active = [
    "SUBSCRIPTION_STATE_ACTIVE",
    "SUBSCRIPTION_STATE_IN_GRACE_PERIOD",
  ].includes(state);
  const expiryMs: number | undefined = data?.lineItems?.[0]?.expiryTime
    ? Date.parse(data.lineItems[0].expiryTime)
    : undefined;

  await upsertEntitlement({
    userId,
    provider: "google_play",
    planId: body.product_id,
    status: active ? "active" : "expired",
    periodEnd: expiryMs ? new Date(expiryMs).toISOString() : null,
    subscriptionId: data?.linkedPurchaseToken ?? body.purchase_token,
  });
  return active;
}

async function verifyApple(body: VerifyRequest, userId: string): Promise<boolean> {
  const secret = Deno.env.get("APPSTORE_SHARED_SECRET");
  if (!secret) {
    console.warn("APPSTORE_SHARED_SECRET missing — cannot verify");
    return false;
  }
  // Legacy verifyReceipt — simple and functional; migrate to the App Store
  // Server API (signed JWSTransaction) before public iOS launch.
  const res = await fetch("https://buy.itunes.apple.com/verifyReceipt", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      "receipt-data": body.purchase_token,
      password: secret,
      "exclude-old-transactions": true,
    }),
  });
  if (!res.ok) {
    console.error("App Store verification HTTP", res.status);
    return false;
  }
  const data: any = await res.json();
  if (data?.status !== 0) return false;

  const latest: any[] = data?.latest_receipt_info ?? [];
  const relevant = latest.filter((t) => t.product_id === body.product_id);
  if (relevant.length === 0) return false;

  const newest = relevant.reduce((a, b) =>
    Number(b.expires_date_ms) > Number(a.expires_date_ms) ? b : a,
  );
  const expiryMs = Number(newest.expires_date_ms);
  const active = expiryMs > Date.now();

  await upsertEntitlement({
    userId,
    provider: "apple",
    planId: body.product_id,
    status: active ? "active" : "expired",
    periodEnd: new Date(expiryMs).toISOString(),
    subscriptionId: newest.original_transaction_id,
  });
  return active;
}

async function upsertEntitlement(e: {
  userId: string;
  provider: string;
  planId: string;
  status: string;
  periodEnd: string | null;
  subscriptionId: string;
}) {
  const entitled = ACTIVE_STATES.includes(e.status) && e.periodEnd !== null;
  const { error } = await supabase.from("subscriptions").upsert({
    user_id: e.userId,
    provider: e.provider,
    provider_subscription_id: e.subscriptionId,
    plan_id: e.planId,
    status: entitled ? "active" : "expired",
    current_period_end: e.periodEnd,
    updated_at: new Date().toISOString(),
  });
  if (error) console.error("entitlement upsert failed", error);
}

// --- Google service-account JWT → access token (RS256 via WebCrypto) -------
async function getGoogleAccessToken(sa: any): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = { alg: "RS256", typ: "JWT" };
  const claim = {
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/androidpublisher",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  };

  const enc = new TextEncoder();
  const b64 = (bytes: Uint8Array) =>
    btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

  const unsigned = `${b64(enc.encode(JSON.stringify(header)))}.${b64(enc.encode(JSON.stringify(claim)))}`;

  const pkcs8 = stripPem(sa.private_key);
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pkcs8,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, enc.encode(unsigned));
  const jwt = `${unsigned}.${b64(new Uint8Array(sig))}`;

  const tokenRes = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });
  const tokenJson: any = await tokenRes.json();
  return tokenJson.access_token;
}

function stripPem(pem: string): Uint8Array {
  const body = pem
    .replace("-----BEGIN PRIVATE KEY-----", "")
    .replace("-----END PRIVATE KEY-----", "")
    .replace(/\s+/g, "");
  const binary = atob(body);
  return Uint8Array.from(binary, (c) => c.charCodeAt(0));
}

function json(body: any, status: number, headers: Record<string, string>) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...headers, "Content-Type": "application/json" },
  });
}
