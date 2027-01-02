// Supabase Edge Function: invite-staff
// A super admin invites a Secretariat member. The new account gets an email
// invitation; the profile row is created here so the account can sign in.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.0";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);

  const url = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const siteUrl = Deno.env.get("VEERORA_SITE_URL") ?? "https://veerora.pages.dev";
  if (!url || !serviceKey || !anonKey) return json({ error: "Server is not configured." }, 500);

  const authHeader = req.headers.get("Authorization") ?? "";
  if (!authHeader.startsWith("Bearer ")) return json({ error: "Not signed in." }, 401);

  const admin = createClient(url, serviceKey);
  const caller = createClient(url, anonKey, { global: { headers: { Authorization: authHeader } } });

  const { data: userData, error: userError } = await caller.auth.getUser();
  if (userError || !userData?.user) return json({ error: "Not signed in." }, 401);

  const { data: callerProfile } = await admin
    .from("profiles")
    .select("role,status")
    .eq("id", userData.user.id)
    .maybeSingle();
  if (!callerProfile || callerProfile.status !== "active" || callerProfile.role !== "super_admin") {
    return json({ error: "Only a super admin can send invitations." }, 403);
  }

  let body: { displayName?: string; username?: string; email?: string; role?: string };
  try {
    body = await req.json();
  } catch {
    return json({ error: "Invalid request." }, 400);
  }

  const email = String(body.email ?? "").trim().toLowerCase();
  const displayName = String(body.displayName ?? "").trim();
  const username = String(body.username ?? "").trim();
  const role = String(body.role ?? "secretariat");
  if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return json({ error: "Enter a valid email address." }, 400);
  if (!displayName) return json({ error: "Enter the member's full name." }, 400);
  if (!["secretariat", "live_operator", "super_admin"].includes(role)) return json({ error: "Invalid role." }, 400);

  const { data: invite, error: inviteError } = await admin.auth.admin.inviteUserByEmail(email, {
    redirectTo: `${siteUrl}/portals/activate.html`,
  });
  if (inviteError || !invite?.user) {
    return json({ error: inviteError?.message ?? "Could not send the invitation." }, 400);
  }

  const { error: profileError } = await admin.from("profiles").upsert(
    {
      id: invite.user.id,
      email,
      display_name: displayName,
      username: username || null,
      role,
      status: "active",
      updated_at: new Date().toISOString(),
    },
    { onConflict: "id" },
  );
  if (profileError) return json({ error: profileError.message }, 400);

  return json({ message: `Invitation sent to ${email}.` });
});
