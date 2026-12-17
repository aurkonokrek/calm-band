import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

function base64UrlEncode(data: Uint8Array | string): string {
  const bytes =
    typeof data === "string" ? new TextEncoder().encode(data) : data;
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const clean = pem
    .replace(/\\n/g, "\n")
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s+/g, "");
  const binary = atob(clean);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes.buffer;
}

async function getGoogleAccessToken(
  clientEmail: string,
  privateKeyPem: string,
): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const payload = base64UrlEncode(
    JSON.stringify({
      iss: clientEmail,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: "https://oauth2.googleapis.com/token",
      iat: now,
      exp: now + 3600,
    }),
  );

  const signingInput = `${header}.${payload}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(privateKeyPem),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(signingInput),
  );
  const jwt = `${signingInput}.${base64UrlEncode(new Uint8Array(signature))}`;

  const tokenRes = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });

  if (!tokenRes.ok) {
    throw new Error(`OAuth token exchange failed: ${tokenRes.status}`);
  }
  const tokenJson = await tokenRes.json();
  return tokenJson.access_token as string;
}

async function getWnsAccessToken(
  packageSid: string,
  clientSecret: string,
): Promise<string> {
  const res = await fetch("https://login.live.com/accesstoken.srf", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "client_credentials",
      client_id: packageSid,
      client_secret: clientSecret,
      scope: "notify.windows.com",
    }),
  });
  if (!res.ok) {
    throw new Error(`WNS OAuth failed: ${res.status}`);
  }
  const json = await res.json();
  return json.access_token as string;
}

function escapeXml(value: string): string {
  return value
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&apos;");
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
      headers: { ...corsHeaders, "Content-Type": "application/json", "Allow": "POST, OPTIONS" },
    });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "Missing Authorization" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const firebaseProjectId = Deno.env.get("FIREBASE_PROJECT_ID");
    const firebaseClientEmail = Deno.env.get("FIREBASE_CLIENT_EMAIL");
    const firebasePrivateKey = Deno.env.get("FIREBASE_PRIVATE_KEY");

    if (!firebaseProjectId || !firebaseClientEmail || !firebasePrivateKey) {
      return new Response(
        JSON.stringify({ error: "Firebase secrets not configured" }),
        {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    // 1. Authenticate requesting user
    const userClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const {
      data: { user },
      error: authError,
    } = await userClient.auth.getUser();
    if (authError || !user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const body = await req.json();
    const alertId = body?.alert_id as string | undefined;
    if (!alertId) {
      return new Response(JSON.stringify({ error: "alert_id is required" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const admin = createClient(supabaseUrl, supabaseServiceKey);

    // 2. Validate alert ownership
    const { data: alert, error: alertError } = await admin
      .from("stress_alerts")
      .select("id, wearer_id, trigger_source, status, heart_rate_snapshot_bpm")
      .eq("id", alertId)
      .single();

    if (alertError || !alert || alert.wearer_id !== user.id) {
      return new Response(
        JSON.stringify({ error: "Alert not found or not owned by caller" }),
        {
          status: 403,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    if (alert.status === "resolved" || alert.status === "cancelled_by_wearer") {
      return new Response(
        JSON.stringify({ error: "Alert is no longer active" }),
        {
          status: 409,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    // 3. Retrieve authorized linked recipients
    const { data: recipients } = await admin
      .from("alert_recipients")
      .select(
        "id, notification_status, emergency_contact_id, emergency_contacts!inner(contact_user_id)",
      )
      .eq("alert_id", alertId);

    const linkedRecipients = (recipients ?? []).filter(
      (r: Record<string, unknown>) =>
        (r.emergency_contacts as Record<string, unknown>)?.contact_user_id !=
        null,
    );

    const dispatchRecipients = linkedRecipients.filter(
      (r: Record<string, unknown>) =>
        r.notification_status !== "sent" && r.notification_status !== "acknowledged",
    );

    if (dispatchRecipients.length === 0) {
      return new Response(
        JSON.stringify({ sent: 0, failed: 0, message: "Already delivered" }),
        {
          status: 200,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    if (linkedRecipients.length === 0) {
      return new Response(
        JSON.stringify({ sent: 0, failed: 0, message: "No linked contacts" }),
        {
          status: 200,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const contactUserIds = Array.from(
      new Set(
        dispatchRecipients.map(
          (r: Record<string, unknown>) =>
            (r.emergency_contacts as Record<string, unknown>)
              .contact_user_id as string,
        ),
      ),
    );

    // 4. Filter out users who disabled notifications, then fetch active tokens
    const { data: enabledProfiles } = await admin
      .from("profiles")
      .select("id")
      .in("id", contactUserIds)
      .eq("notifications_enabled", true);

    const enabledUserIds = (enabledProfiles ?? []).map(
      (p: Record<string, unknown>) => p.id as string,
    );

    const { data: tokens } = enabledUserIds.length > 0
      ? await admin
          .from("fcm_device_tokens")
          .select("id, user_id, token, platform")
          .in("user_id", enabledUserIds)
          .eq("is_active", true)
      : { data: [] };

    const accessToken = await getGoogleAccessToken(
      firebaseClientEmail,
      firebasePrivateKey,
    );
    const fcmUrl = `https://fcm.googleapis.com/v1/projects/${firebaseProjectId}/messages:send`;

    const isManual = alert.trigger_source === "manual_sos";
    const title = isManual
      ? "Calm Band: Manual SOS Alert"
      : "Calm Band: Panic Detection Alert";
    const hrText = alert.heart_rate_snapshot_bpm
      ? ` (HR ${alert.heart_rate_snapshot_bpm} BPM)`
      : "";
    const bodyText = `Emergency alert requires your attention${hrText}.`;
    const notifType = isManual ? "emergency_sos" : "automatic_panic";

    // Persist Notification Center records idempotently for each linked contact
    for (const contactUserId of contactUserIds) {
      const { data: existingNotif } = await admin
        .from("notifications")
        .select("id")
        .eq("user_id", contactUserId)
        .eq("reference_id", alert.id)
        .eq("type", notifType)
        .maybeSingle();

      if (!existingNotif) {
        await admin.from("notifications").insert({
          user_id: contactUserId,
          type: notifType,
          title,
          body: bodyText,
          is_read: false,
          reference_id: alert.id,
          route: "/emergency-contact/alert-detail",
        });
      }
    }

    let sentCount = 0;
    let failedCount = 0;
    const deliveredUserIds = new Set<string>();
    const wnsSid = Deno.env.get("WNS_PACKAGE_SID");
    const wnsSecret = Deno.env.get("WNS_CLIENT_SECRET");
    let wnsAccessToken: string | null = null;

    for (const tokenRow of tokens ?? []) {
      const platform = (tokenRow.platform as string) ?? "android";

      if (platform === "windows") {
        if (!wnsSid || !wnsSecret) {
          failedCount++;
          continue;
        }
        if (!wnsAccessToken) {
          wnsAccessToken = await getWnsAccessToken(wnsSid, wnsSecret);
        }
        const toastXml =
          `<toast launch="alert_id=${escapeXml(alert.id)}">` +
          `<visual><binding template="ToastGeneric">` +
          `<text>${escapeXml(title)}</text>` +
          `<text>${escapeXml(bodyText)}</text>` +
          `</binding></visual></toast>`;

        const wnsRes = await fetch(tokenRow.token as string, {
          method: "POST",
          headers: {
            Authorization: `Bearer ${wnsAccessToken}`,
            "Content-Type": "text/xml",
            "X-WNS-Type": "wns/toast",
          },
          body: toastXml,
        });

        if (wnsRes.ok) {
          sentCount++;
          deliveredUserIds.add(tokenRow.user_id as string);
        } else {
          failedCount++;
          if (wnsRes.status === 404 || wnsRes.status === 410) {
            await admin
              .from("fcm_device_tokens")
              .update({
                is_active: false,
                updated_at: new Date().toISOString(),
              })
              .eq("id", tokenRow.id);
          }
        }
        continue;
      }

      const res = await fetch(fcmUrl, {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token: tokenRow.token,
            notification: { title, body: bodyText },
            data: {
              alert_id: alert.id,
              trigger_source: alert.trigger_source,
            },
            android: { priority: "high" },
          },
        }),
      });

      if (res.ok) {
        sentCount++;
        deliveredUserIds.add(tokenRow.user_id as string);
      } else {
        failedCount++;
        const errText = await res.text();
        if (errText.includes("UNREGISTERED")) {
          await admin
            .from("fcm_device_tokens")
            .update({ is_active: false, updated_at: new Date().toISOString() })
            .eq("id", tokenRow.id);
        }
      }
    }

    // 5. Update alert_recipients delivery status
    const nowIso = new Date().toISOString();
    for (const rec of dispatchRecipients) {
      const contactUserId = (
        rec.emergency_contacts as Record<string, unknown>
      ).contact_user_id as string;
      const delivered = deliveredUserIds.has(contactUserId);
      await admin
        .from("alert_recipients")
        .update({
          notification_status: delivered ? "sent" : "failed",
          notified_at: nowIso,
        })
        .eq("id", rec.id);
    }

    return new Response(
      JSON.stringify({ sent: sentCount, failed: failedCount }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: (err as Error).message ?? "Internal error" }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});
