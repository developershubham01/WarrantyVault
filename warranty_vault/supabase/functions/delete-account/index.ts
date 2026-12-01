// deno-lint-ignore-file no-explicit-any
// WarrantyVault · Edge Function: delete-account
//
// Final step of the in-app account deletion flow (docs/09): after the
// client RPC `delete_user_data()` removed all user-owned rows, this
// function (called by the client with the user's JWT) purges storage
// objects and the auth user itself — actions that require the service role.
//
// The client calls this best-effort; DB rows are already gone either way.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { autoRefreshToken: false, persistSession: false } },
);

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });

  try {
    const token = (req.headers.get("Authorization") ?? "").replace("Bearer ", "");
    const { data: userData, error } = await admin.auth.getUser(token);
    if (error || !userData?.user) {
      return new Response(JSON.stringify({ error: "unauthorized" }), {
        status: 401,
        headers: { ...cors, "Content-Type": "application/json" },
      });
    }
    const userId = userData.user.id;

    // 1) Purge storage objects in all private buckets (first path segment
    //    is the user id by convention — docs/06).
    for (const bucket of ["product-documents", "product-images", "avatars"]) {
      const { data: objects } = await admin.storage.from(bucket).list(userId, {
        limit: 1000,
      });
      const paths = (objects ?? []).map((o: any) => `${userId}/${o.name}`);
      if (paths.length > 0) {
        await admin.storage.from(bucket).remove(paths);
      }
    }

    // 2) Revoke all refresh sessions, then delete the auth user.
    await admin.auth.signOut(userId as any).catch(() => {});
    const { error: deleteError } = await admin.auth.deleteUser(userId);
    if (deleteError) {
      console.error("auth user deletion failed", deleteError);
      return new Response(JSON.stringify({ error: "delete_failed" }), {
        status: 500,
        headers: { ...cors, "Content-Type": "application/json" },
      });
    }

    return new Response(JSON.stringify({ deleted: true }), {
      headers: { ...cors, "Content-Type": "application/json" },
    });
  } catch (e) {
    console.error("delete-account failed", e);
    return new Response(JSON.stringify({ error: "unexpected" }), {
      status: 500,
      headers: { ...cors, "Content-Type": "application/json" },
    });
  }
});
