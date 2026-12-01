// deno-lint-ignore-file no-explicit-any
// WarrantyVault · Edge Function: send-expiry-reminders
//
// Server-side reminder dispatch (docs/07 "Backend scheduler sends push
// notifications when server-side delivery is required"). Schedule with
// Supabase cron (see supabase/README.md) every 15 minutes.
//
// Secrets (set via `supabase secrets set`):
//   FCM_SERVER_KEY  — FCM legacy server key or OAuth token source
//   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY — injected automatically
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);

// Mirrors the client's dedupe key: p:{productId}:{daysBefore}:{expiryIso}
const dedupeKey = (productId: string, daysBefore: number, expiryIso: string) =>
  `p:${productId}:${daysBefore}:${expiryIso.slice(0, 10)}`;

Deno.serve(async () => {
  const nowIso = new Date().toISOString();
  const dispatched: string[] = [];
  const failures: string[] = [];

  // 1) Due jobs that are still pending within the last 48h.
  const { data: jobs, error: jobsError } = await supabase
    .from("notification_jobs")
    .select("id, user_id, product_id, dedupe_key, reminder_date")
    .eq("status", "pending")
    .lte("scheduled_for", nowIso)
    .gte("scheduled_for", new Date(Date.now() - 48 * 3600 * 1000).toISOString());

  if (jobsError) {
    return new Response(JSON.stringify({ error: jobsError.message }), { status: 500 });
  }

  for (const job of jobs ?? []) {
    // 2) Re-validate the product (expiry edited / archived / deleted void it).
    const { data: product } = await supabase
      .from("products")
      .select("name, warranty_end_date, is_archived, dates_confirmed")
      .eq("id", job.product_id)
      .maybeSingle();

    if (!product || product.is_archived || !product.dates_confirmed) {
      await supabase.from("notification_jobs").delete().eq("id", job.id);
      continue;
    }

    // Expiry changed after scheduling → drop the stale job; the device
    // re-schedules on next sync.
    if (
      product.warranty_end_date &&
      job.reminder_date !== product.warranty_end_date &&
      !job.dedupe_key.endsWith(product.warranty_end_date)
    ) {
      const expiryPart = job.dedupe_key.split(":")[3];
      if (expiryPart !== product.warranty_end_date) {
        await supabase.from("notification_jobs").delete().eq("id", job.id);
        continue;
      }
    }

    // 3) Device tokens for this user.
    const { data: tokens } = await supabase
      .from("device_tokens")
      .select("fcm_token")
      .eq("user_id", job.user_id);

    if (!tokens || tokens.length === 0) {
      await supabase
        .from("notification_jobs")
        .update({ status: "sent", sent_at: new Date().toISOString() })
        .eq("id", job.id);
      continue;
    }

    // 4) Send via FCM (HTTP legacy API; swap for v1 + OAuth in hardening).
    let sentAll = true;
    for (const t of tokens) {
      const ok = await sendFcm(t.fcm_token, {
        type: "warranty_expiry",
        product_id: job.product_id,
        dedupe_key: job.dedupe_key,
      });
      if (!ok) sentAll = false;
    }

    if (sentAll) {
      await supabase
        .from("notification_jobs")
        .update({ status: "sent", sent_at: new Date().toISOString() })
        .eq("id", job.id);
      dispatched.push(job.id);
    } else {
      failures.push(job.id);
    }
  }

  return new Response(
    JSON.stringify({ dispatched: dispatched.length, failures: failures.length }),
    { headers: { "Content-Type": "application/json" } },
  );
});

function daysBetween(from: Date, to: Date): number {
  return Math.round((to.getTime() - from.getTime()) / 86400000);
}

async function sendFcm(token: string, data: Record<string, string>): Promise<boolean> {
  const key = Deno.env.get("FCM_SERVER_KEY");
  if (!key) {
    console.warn("FCM_SERVER_KEY not configured — push disabled (fail-soft)");
    return true; // local reminders + in-app center cover delivery
  }
  try {
    const res = await fetch("https://fcm.googleapis.com/fcm/send", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `key=${key}`,
      },
      body: JSON.stringify({
        to: token,
        priority: "high",
        data, // minimal payload per docs/07 — no sensitive content
        notification: {
          title: "Warranty expiring soon",
          body: "A product warranty is ending soon. Open WarrantyVault for details.",
        },
      }),
    });
    return res.ok;
  } catch (e) {
    console.error("FCM send failed", e);
    return false;
  }
}
