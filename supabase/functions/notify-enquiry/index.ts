// notify-enquiry: emails the owner about each new website enquiry, via Resend.
// Called by the database trigger public.enquiries_notify() (see supabase/migrations/*_enquiry_alerts.sql)
// with the new row as {"record": {...}} and a shared secret in the x-webhook-secret header.
//
// Secrets (Supabase dashboard → Edge Functions → Secrets; never in the repo):
//   RESEND_API_KEY          Resend API key (re_...)
//   ALERT_TO                where alerts go; comma-separated for more than one address
//   ALERT_FROM              optional sender, e.g. "Mativio <alerts@your-domain>". It needs a verified Resend domain;
//                           until then Resend's onboarding sender is used, which can only send to your Resend account's email
//   ENQUIRY_WEBHOOK_SECRET  set automatically; must match the Vault secret "enquiry_webhook_secret"

const esc = (v: unknown) =>
  String(v ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]!);

const FORM_LABEL: Record<string, string> = {
  enquiry: "Viewing request / question",
  notify: "Notify me / register interest",
  requirement: "Matching-home alert",
  contact: "Contact form",
};

const FIELDS: [string, string][] = [
  ["kind", "Request"], ["home", "Home"], ["viewing_type", "Viewing type"], ["viewing_date", "Preferred date"],
  ["slot", "Preferred time (IST)"], ["name", "Name"], ["phone", "Phone"], ["email", "Email"], ["message", "Message"],
  ["locality", "Locality"], ["size", "Size"], ["budget", "Budget"], ["move_in", "Move in"], ["ref", "Reference"],
  ["page", "Sent from page"], ["created_at", "Received (UTC)"],
];

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("Method not allowed", { status: 405 });

  const expected = Deno.env.get("ENQUIRY_WEBHOOK_SECRET");
  if (!expected || req.headers.get("x-webhook-secret") !== expected) return new Response("Forbidden", { status: 403 });

  const apiKey = Deno.env.get("RESEND_API_KEY");
  const to = (Deno.env.get("ALERT_TO") ?? "").split(",").map((s) => s.trim()).filter(Boolean);
  if (!apiKey || !to.length) return new Response("Alerts not configured yet (RESEND_API_KEY / ALERT_TO)", { status: 200 });

  let record: Record<string, unknown>;
  try { record = (await req.json()).record ?? {}; } catch { return new Response("Bad JSON", { status: 400 }); }

  const form = String(record.form ?? "");
  const what = form === "enquiry" ? String(record.kind || "Enquiry") : FORM_LABEL[form] ?? "Enquiry";
  const subject = `New ${what.toLowerCase()}: ${record.home || record.locality || record.name || "website"}${record.ref ? ` (${record.ref})` : ""}`.slice(0, 180);
  const rows = FIELDS.filter(([k]) => record[k] != null && record[k] !== "")
    .map(([k, label]) => `<tr><td style="padding:6px 12px 6px 0;color:#525A58;vertical-align:top">${esc(label)}</td><td style="padding:6px 0;color:#142235"><b>${esc(record[k])}</b></td></tr>`)
    .join("");
  const html = `<div style="font-family:Arial,Helvetica,sans-serif;font-size:15px;line-height:1.5;color:#142235">
  <p style="margin:0 0 4px;color:#80613C;letter-spacing:.2em;font-size:12px">MATIVIO</p>
  <h2 style="margin:0 0 12px;font-weight:600">${esc(FORM_LABEL[form] ?? "New enquiry")}</h2>
  <table style="border-collapse:collapse">${rows}</table>
  <p style="margin:16px 0 0;color:#525A58;font-size:13px">Viewing times are the visitor's preference until you confirm them. Reply by phone or WhatsApp, then update the row's status in Supabase (Table Editor → enquiries).</p></div>`;
  const text = FIELDS.filter(([k]) => record[k] != null && record[k] !== "").map(([k, l]) => `${l}: ${record[k]}`).join("\n");

  const r = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: { Authorization: `Bearer ${apiKey}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      from: Deno.env.get("ALERT_FROM") || "Mativio alerts <onboarding@resend.dev>",
      to, subject, html, text,
      ...(record.email ? { reply_to: String(record.email) } : {}),
    }),
  });
  const body = await r.text();
  if (!r.ok) console.error("Resend error", r.status, body);
  return new Response(r.ok ? "sent" : `resend ${r.status}`, { status: r.ok ? 200 : 502 });
});
