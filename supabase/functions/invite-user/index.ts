// Supabase Edge Function. Uses native fetch only: no npm packages or client secrets.
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
function reply(status: number, message: string) {
  return new Response(JSON.stringify({ message }), {
    status, headers: { ...cors, "Content-Type": "application/json" },
  });
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (request.method !== "POST") return reply(405, "Método no permitido.");
  const url = Deno.env.get("SUPABASE_URL");
  let secret = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  try {
    secret = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}").default ?? secret;
  } catch (_) { return reply(503, "Configuración de servidor no válida."); }
  const authorization = request.headers.get("Authorization");
  if (!url || !secret) return reply(503, "Servicio de invitaciones no configurado.");
  if (!authorization?.startsWith("Bearer ")) return reply(401, "Inicia sesión.");
  try {
    // Verify the JWT with Auth; don't trust the client or decode without validation.
    const userResponse = await fetch(`${url}/auth/v1/user`, {
      headers: { apikey: secret, Authorization: authorization },
    });
    if (!userResponse.ok) return reply(401, "Sesión no válida.");
    const user = await userResponse.json();
    const headers: Record<string, string> = { apikey: secret, "Content-Type": "application/json" };
    if (!secret.startsWith("sb_secret_")) headers.Authorization = `Bearer ${secret}`;
    const profileResponse = await fetch(
      `${url}/rest/v1/profiles?id=eq.${encodeURIComponent(user.id)}&select=role,enabled`,
      { headers },
    );
    if (!profileResponse.ok) return reply(503, "No se pudo verificar el permiso.");
    const profiles = await profileResponse.json();
    if (profiles[0]?.role !== "administrator" || profiles[0]?.enabled !== true) {
      return reply(403, "Solo el administrador puede invitar usuarios.");
    }
    const body = await request.json();
    const email = typeof body.email === "string" ? body.email.trim() : "";
    const role = body.role;
    if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) ||
      !["administrator", "technician"].includes(role)) {
      return reply(400, "Correo o rol no válido.");
    }
    const redirect = "co.scanuts.app://auth-callback";
    const invitation = await fetch(`${url}/auth/v1/invite?redirect_to=${encodeURIComponent(redirect)}`, {
      method: "POST", headers, body: JSON.stringify({ email }),
    });
    if (!invitation.ok) return reply(422, "No se pudo invitar. Revisa si el correo ya existe y la configuración de correo de Supabase.");
    const invited = await invitation.json();
    const invitedId = invited.id ?? invited.user?.id;
    if (!invitedId) return reply(502, "La invitación no devolvió una cuenta válida.");
    // Auth trigger creates guest first. The client cannot promote itself through metadata.
    const assigned = await fetch(`${url}/rest/v1/profiles?id=eq.${encodeURIComponent(invitedId)}`, {
      method: "PATCH", headers: { ...headers, Prefer: "return=representation" },
      body: JSON.stringify({ role, enabled: true }),
    });
    if (!assigned.ok || (await assigned.json()).length !== 1) {
      return reply(502, "La cuenta fue invitada, pero debes asignar su rol desde Supabase antes de usarla.");
    }
    return reply(200, "Invitación enviada.");
  } catch (_) {
    return reply(500, "No se pudo completar la invitación.");
  }
});
