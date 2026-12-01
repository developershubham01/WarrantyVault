export interface Env {
  DB: D1Database;
  BUCKET?: R2Bucket;
}

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, x-user-id, Authorization",
};

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    if (request.method === "OPTIONS") {
      return new Response(null, { headers: corsHeaders });
    }

    const url = new URL(request.url);

    // Health check
    if (url.pathname === "/" || url.pathname === "/health") {
      return new Response(
        JSON.stringify({ status: "healthy", service: "warranty-vault-cloudflare-d1", time: new Date().toISOString() }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const userId = request.headers.get("x-user-id") || request.headers.get("authorization")?.replace("Bearer ", "");
    if (!userId) {
      return new Response(JSON.stringify({ error: "Missing x-user-id header" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // 1. PULL: Fetch updates since a given timestamp
    if (url.pathname === "/sync/pull" && request.method === "GET") {
      const since = url.searchParams.get("since") || "1970-01-01T00:00:00.000Z";

      const [products, documents, reminders, events, tombstones] = await Promise.all([
        env.DB.prepare("SELECT * FROM products WHERE user_id = ? AND updated_at > ?").bind(userId, since).all(),
        env.DB.prepare("SELECT * FROM product_documents WHERE user_id = ? AND updated_at > ?").bind(userId, since).all(),
        env.DB.prepare("SELECT * FROM reminders WHERE user_id = ? AND updated_at > ?").bind(userId, since).all(),
        env.DB.prepare("SELECT * FROM service_events WHERE user_id = ? AND updated_at > ?").bind(userId, since).all(),
        env.DB.prepare("SELECT * FROM sync_tombstones WHERE user_id = ? AND deleted_at > ?").bind(userId, since).all(),
      ]);

      return new Response(
        JSON.stringify({
          products: products.results,
          documents: documents.results,
          reminders: reminders.results,
          serviceEvents: events.results,
          tombstones: tombstones.results,
          serverTime: new Date().toISOString(),
        }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // 2. PUSH: Upsert dirty records sent from Flutter app
    if (url.pathname === "/sync/push" && request.method === "POST") {
      const body: any = await request.json();
      const now = new Date().toISOString();

      const statements: D1PreparedStatement[] = [];

      // Upsert products
      if (Array.isArray(body.products)) {
        for (const p of body.products) {
          statements.push(
            env.DB.prepare(`
              INSERT INTO products (
                id, user_id, brand, model_name, category, purchase_date,
                warranty_duration_months, warranty_end_date, serial_number,
                purchase_price, currency, retailer, notes, updated_at
              ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
              ON CONFLICT(id) DO UPDATE SET
                brand=excluded.brand,
                model_name=excluded.model_name,
                category=excluded.category,
                purchase_date=excluded.purchase_date,
                warranty_duration_months=excluded.warranty_duration_months,
                warranty_end_date=excluded.warranty_end_date,
                serial_number=excluded.serial_number,
                purchase_price=excluded.purchase_price,
                currency=excluded.currency,
                retailer=excluded.retailer,
                notes=excluded.notes,
                updated_at=excluded.updated_at
            `).bind(
              p.id, userId, p.brand, p.modelName, p.category, p.purchaseDate,
              p.warrantyDurationMonths, p.warrantyEndDate, p.serialNumber ?? null,
              p.purchasePrice ?? null, p.currency ?? 'INR', p.retailer ?? null,
              p.notes ?? null, now
            )
          );
        }
      }

      // Upsert documents metadata
      if (Array.isArray(body.documents)) {
        for (const d of body.documents) {
          statements.push(
            env.DB.prepare(`
              INSERT INTO product_documents (
                id, product_id, user_id, type, file_url, file_name, file_size_bytes, mime_type, updated_at
              ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
              ON CONFLICT(id) DO UPDATE SET
                file_url=excluded.file_url,
                file_name=excluded.file_name,
                updated_at=excluded.updated_at
            `).bind(
              d.id, d.productId, userId, d.type, d.fileUrl, d.fileName,
              d.fileSizeBytes ?? null, d.mimeType ?? null, now
            )
          );
        }
      }

      // Record deletions / tombstones
      if (Array.isArray(body.tombstones)) {
        for (const t of body.tombstones) {
          statements.push(
            env.DB.prepare(`
              INSERT INTO sync_tombstones (id, table_name, record_id, user_id, deleted_at)
              VALUES (?, ?, ?, ?, ?)
            `).bind(t.id || crypto.randomUUID(), t.tableName, t.recordId, userId, now)
          );
          if (t.tableName === "products") {
            statements.push(env.DB.prepare("DELETE FROM products WHERE id = ? AND user_id = ?").bind(t.recordId, userId));
          } else if (t.tableName === "product_documents") {
            statements.push(env.DB.prepare("DELETE FROM product_documents WHERE id = ? AND user_id = ?").bind(t.recordId, userId));
          }
        }
      }

      if (statements.length > 0) {
        await env.DB.batch(statements);
      }

      return new Response(
        JSON.stringify({ success: true, pushedCount: statements.length, syncedAt: now }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // 3. R2 File Storage (Upload / Download)
    if (url.pathname.startsWith("/files/") && env.BUCKET) {
      const fileKey = url.pathname.replace("/files/", "");

      if (request.method === "PUT") {
        await env.BUCKET.put(fileKey, request.body, {
          httpMetadata: { contentType: request.headers.get("content-type") || "application/octet-stream" },
          customMetadata: { userId },
        });
        return new Response(JSON.stringify({ success: true, key: fileKey }), {
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      if (request.method === "GET") {
        const object = await env.BUCKET.get(fileKey);
        if (!object) {
          return new Response("File not found", { status: 404, headers: corsHeaders });
        }
        const headers = new Headers(corsHeaders);
        object.writeHttpMetadata(headers);
        headers.set("etag", object.httpEtag);
        return new Response(object.body, { headers });
      }
    }

    return new Response(JSON.stringify({ error: "Route not found" }), {
      status: 404,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  },
};

