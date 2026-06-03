import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

interface NotificationPayload {
  user_id: string;
  title: string;
  body?: string;
  type: string;
  ref_id?: string;
}

serve(async (req) => {
  const auth = req.headers.get("Authorization") ?? "";
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL") ?? "",
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
    { global: { headers: { Authorization: auth } } },
  );

  const { user_id, title, body, type, ref_id }: NotificationPayload =
    await req.json();

  if (!user_id || !title) {
    return new Response("Missing user_id or title", { status: 400 });
  }

  const { data: tokens, error } = await supabase
    .from("device_tokens")
    .select("token, platform")
    .eq("user_id", user_id);

  if (error || !tokens || tokens.length === 0) {
    return new Response("No device tokens found", { status: 200 });
  }

  const fcmServerKey = Deno.env.get("FCM_SERVER_KEY") ?? "";
  if (!fcmServerKey) {
    return new Response("FCM_SERVER_KEY not configured", { status: 200 });
  }

  const results: PromiseSettledResult<Response>[] = [];

  for (const t of tokens) {
    const message: Record<string, unknown> = {
      to: t.token,
      priority: "high",
      notification: {
        title,
        body: body ?? "",
        sound: "default",
      },
      data: {
        type,
        ref_id: ref_id ?? "",
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
    };

    if (t.platform === "web") {
      message.webpush = {
        headers: { Urgency: "high" },
        notification: {
          title,
          body: body ?? "",
          icon: "/favicon.png",
          click_action: "FLUTTER_NOTIFICATION_CLICK",
        },
        fcm_options: { link: "/" },
      };
    }

    if (t.platform === "android") {
      message.android = {
        priority: "high",
        notification: {
          channel_id: "clinique_chat_default",
          priority: "high",
          default_sound: true,
        },
      };
    }

    if (t.platform === "ios") {
      message.apns = {
        headers: { "apns-priority": "10" },
        payload: {
          aps: {
            alert: { title, body: body ?? "" },
            sound: "default",
            badge: 1,
          },
        },
      };
    }

    const p = fetch("https://fcm.googleapis.com/fcm/send", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `key=${fcmServerKey}`,
      },
      body: JSON.stringify(message),
    });
    results.push(await Promise.allSettled([p]).then((r) => r[0]));
  }

  const succeeded = results.filter(
    (r) => r.status === "fulfilled" && (r.value as Response).ok,
  ).length;

  return new Response(
    JSON.stringify({ sent: succeeded, total: tokens.length }),
    {
      headers: { "Content-Type": "application/json" },
      status: 200,
    },
  );
});
