// Supabase Edge Function: toyyibpay-callback
// ToyyibPay POSTs (application/x-www-form-urlencoded) here after a payment so
// the payments ledger is marked paid server-side (no secret needed, no JWT).
//
// Deploy: supabase functions deploy toyyibpay-callback --no-verify-jwt

import { createClient } from "npm:@supabase/supabase-js@2";

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("ok");

  try {
    const raw = await req.text();
    const params = new URLSearchParams(raw);
    const billCode = params.get("billcode");
    const statusId = params.get("status_id");
    const refNo = params.get("refno");

    if (!billCode) return new Response("missing billcode", { status: 400 });

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    // status_id == "1" means successful payment in ToyyibPay's callback payload
    await supabase
      .from("payments")
      .update({
        status: statusId === "1" ? "paid" : "failed",
        ref_no: refNo,
        paid_at: statusId === "1" ? new Date().toISOString() : null,
      })
      .eq("bill_code", billCode);

    return new Response("ok");
  } catch (err) {
    return new Response(String(err), { status: 500 });
  }
});
