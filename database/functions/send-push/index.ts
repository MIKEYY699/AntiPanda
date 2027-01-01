// Supabase > Edge Functions > send-push. Sends each new notification to the
// person's phones. Called by the database (see send_push.sql).
import { createClient } from "npm:@supabase/supabase-js@2";
import { JWT } from "npm:google-auth-library@9";

Deno.serve(async (req) => {
  // Only our own database may call this
  const secret = Deno.env.get("WEBHOOK_SECRET");
  if (!secret || req.headers.get("x-webhook-secret") !== secret) {
    return new Response("Not allowed", { status: 401 });
  }

  const { record } = await req.json(); // the new notification row

  const db = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const { data: phones, error } = await db
    .from("device_tokens")
    .select("token")
    .eq("user_id", record.user_id);
  if (error) {
    console.error(error.message);
    return new Response(error.message, { status: 500 });
  }
  if (!phones?.length) return new Response("No phone registered");

  // Log in to Firebase
  const account = JSON.parse(Deno.env.get("FIREBASE_SERVICE_ACCOUNT")!);
  const jwt = new JWT({
    email: account.client_email,
    key: account.private_key,
    scopes: ["https://www.googleapis.com/auth/firebase.messaging"],
  });
  const { access_token } = await jwt.authorize();

  // Tapping the alert opens this order. Firebase only accepts text here.
  const data: Record<string, string> = {};
  if (record.id != null) data.notification_id = String(record.id);
  if (record.order_id != null) data.order_id = String(record.order_id);

  let sent = 0;
  const problems: string[] = [];
  for (const { token } of phones) {
    try {
      const res = await fetch(
        `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${access_token}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            message: {
              token,
              notification: { title: record.title, body: record.message },
              data,
              android: { priority: "high", notification: { channel_id: "order_alerts" } },
              apns: { payload: { aps: { sound: "default" } } },
            },
          }),
        },
      );
      const answer = await res.text();
      if (res.ok) {
        sent++;
        continue;
      }
      console.error("FCM refused", res.status, answer);
      problems.push(`${res.status} ${answer.match(/"status":\s*"(\w+)"/)?.[1] ?? ""}`.trim());
      // The app was removed from that phone, so forget it
      if (res.status === 404) {
        await db.from("device_tokens").delete().eq("token", token);
      }
    } catch (e) {
      // One phone failing must not stop the others
      console.error("Could not reach FCM", e);
      problems.push("no connection");
    }
  }

  const summary = `Sent to ${sent} of ${phones.length}` +
    (problems.length ? `. Refused: ${problems.join(", ")}` : "");
  return new Response(summary, { status: sent ? 200 : 502 });
});
