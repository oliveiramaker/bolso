import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "GET") {
    return Response.json({ error: "method_not_allowed" }, { status: 405, headers: corsHeaders });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  if (!supabaseUrl || !anonKey) {
    return Response.json({ error: "supabase_not_configured" }, { status: 503, headers: corsHeaders });
  }

  const authorization = req.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return Response.json({ error: "unauthorized" }, { status: 401, headers: corsHeaders });
  }

  const supabase = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: { user }, error } = await supabase.auth.getUser();
  if (error || !user) {
    return Response.json({ error: "unauthorized" }, { status: 401, headers: corsHeaders });
  }

  const provider = (Deno.env.get("OPEN_FINANCE_PROVIDER") || "").toLowerCase();
  const providerConfigured = provider === "pluggy"
    && Boolean(Deno.env.get("PLUGGY_CLIENT_ID"))
    && Boolean(Deno.env.get("PLUGGY_CLIENT_SECRET"));

  return Response.json({
    enabled: providerConfigured,
    provider: provider || null,
    environment: providerConfigured ? "configured" : "not_configured",
    capabilities: { accounts: false, transactions: false, payments: false },
    message: providerConfigured
      ? "Provider credentials are present. OAuth/consent and synchronization endpoints are not implemented yet."
      : "Open Finance provider is not configured. No bank connection is active.",
  }, { headers: { ...corsHeaders, "Content-Type": "application/json" } });
});
