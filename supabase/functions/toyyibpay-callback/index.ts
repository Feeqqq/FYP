// Supabase Edge Function: toyyibpay-callback
// ToyyibPay POSTs (application/x-www-form-urlencoded) here after a payment.
// Because verify_jwt is off, we verify status=1 server-to-server against
// ToyyibPay's getBillTransactions API before marking a payment row paid.
//
// Required secrets:
//   TOYYIBPAY_SECRET_KEY
// Optional:
//   TOYYIBPAY_BASE_URL (defaults to the sandbox https://dev.toyyibpay.com)
//
// Deploy: supabase functions deploy toyyibpay-callback --no-verify-jwt

import { createClient } from "npm:@supabase/supabase-js@2";

const envVar = (name: string): string => {
  const direct = Deno.env.get(name);
  if (direct && direct.trim()) return direct.trim();
  try {
    for (const [k, v] of Object.entries(Deno.env.toObject())) {
      if (k.toUpperCase() === name.toUpperCase() && v && String(v).trim()) {
        return String(v).trim();
      }
    }
  } catch (_) { /* ignore */ }
  return "";
};

type VerifyResult =
  | { ok: true; paid: boolean }
  | { ok: false; error: string };

// Verifies a bill's payment status with ToyyibPay's getBillTransactions API.
// Per https://toyyibpay.com/apireference/#gbt:
//   POST {baseUrl}/index.php/api/getBillTransactions
//   Params: billCode, userSecretKey, billpaymentStatus (optional; "1" = success)
//   billpaymentStatus values: "1" = successful, "2"/"4" = pending, "3" = failed
async function verifyPaid(
  billCode: string,
  baseUrl: string,
  secretKey: string,
): Promise<VerifyResult> {
  if (!secretKey) {
    return { ok: false, error: "TOYYIBPAY_SECRET_KEY is not configured" };
  }

  const form = new URLSearchParams({
    billCode,
    userSecretKey: secretKey,
    billpaymentStatus: "1",
  });

  let res: Response;
  try {
    res = await fetch(`${baseUrl}/index.php/api/getBillTransactions`, {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: form.toString(),
    });
  } catch (err) {
    return { ok: false, error: `ToyyibPay verification request failed: ${String(err)}` };
  }

  if (!res.ok) {
    return { ok: false, error: `ToyyibPay verification HTTP ${res.status}` };
  }

  let data: unknown;
  try {
    data = await res.json();
  } catch {
    return { ok: false, error: "ToyyibPay verification returned invalid JSON" };
  }

  if (!Array.isArray(data)) {
    return { ok: false, error: "ToyyibPay verification returned unexpected payload" };
  }

  const paid = data.some(
    (tx) =>
      tx !== null &&
      typeof tx === "object" &&
      String((tx as Record<string, unknown>).billpaymentStatus) === "1",
  );
  return { ok: true, paid };
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("ok");

  try {
    const raw = await req.text();
    const params = new URLSearchParams(raw);
    const billCode = params.get("billcode");
    // ToyyibPay FPX callbacks send "status"; DuitNow QR also sends "status_id".
    const statusId = params.get("status_id") ?? params.get("status");
    const refNo = params.get("refno");

    if (!billCode) return new Response("missing billcode", { status: 400 });

    const admin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    if (statusId === "1") {
      const baseUrl = (envVar("TOYYIBPAY_BASE_URL") || "https://dev.toyyibpay.com")
        .replace(/\/+$/, "");
      const secretKey = envVar("TOYYIBPAY_SECRET_KEY");
      const verification = await verifyPaid(billCode, baseUrl, secretKey);

      if (!verification.ok) {
        return new Response(verification.error, { status: 502 });
      }
      if (!verification.paid) {
        return new Response("payment not verified", { status: 409 });
      }

      // Only update existing payment rows; never insert from the callback.
      const { error } = await admin
        .from("payments")
        .update({
          status: "paid",
          ref_no: refNo,
          paid_at: new Date().toISOString(),
        })
        .eq("bill_code", billCode);

      if (error) return new Response(error.message, { status: 500 });
      return new Response("ok");
    }

    // Do not downgrade a row that was already verified and marked paid.
    const { error } = await admin
      .from("payments")
      .update({
        status: "failed",
        ref_no: refNo,
        paid_at: null,
      })
      .eq("bill_code", billCode)
      .neq("status", "paid");

    if (error) return new Response(error.message, { status: 500 });
    return new Response("ok");
  } catch (err) {
    return new Response(String(err), { status: 500 });
  }
});
