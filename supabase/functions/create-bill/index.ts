// Supabase Edge Function: create-bill
// Creates a ToyyibPay bill server-side so the TOYYIBPAY_SECRET_KEY never ships
// inside the Flutter app bundle.
//
// Required secrets (supabase secrets set ...):
//   TOYYIBPAY_SECRET_KEY, TOYYIBPAY_CATEGORY_CODE
// Optional:
//   TOYYIBPAY_BASE_URL (defaults to the sandbox https://dev.toyyibpay.com)
//
// Deploy: supabase functions deploy create-bill --no-verify-jwt=false

import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabase = createClient(
      supabaseUrl,
      Deno.env.get("SUPABASE_ANON_KEY")!,
      { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } },
    );
    const admin = createClient(
      supabaseUrl,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const { data: userData, error: userError } = await supabase.auth.getUser();
    if (userError || !userData?.user) return json({ error: "Not authenticated" }, 401);

    const body = await req.json();
    const { matchId, team, position, playerName, playerEmail } = body ?? {};
    if (!matchId || !team || !position) {
      return json({ error: "matchId, team, and position are required" }, 400);
    }

    // Read authoritative price and match state server-side (never trust client price).
    const { data: match, error: matchError } = await admin
      .from("matches")
      .select("price_per_player, is_ended")
      .eq("id", matchId)
      .maybeSingle();
    if (matchError) {
      if (matchError.code === "22P02") return json({ error: "MATCH NOT FOUND" }, 404);
      return json({ error: "FAILED TO LOAD MATCH", detail: matchError.message }, 500);
    }
    if (!match) {
      return json({ error: "MATCH NOT FOUND" }, 404);
    }
    if (match.is_ended) {
      return json({ error: "MATCH ALREADY ENDED" }, 409);
    }

    const price = Number(match.price_per_player);
    if (!Number.isFinite(price) || price < 0) {
      return json({ error: "INVALID MATCH PRICE" }, 500);
    }

    // Same fee math as the checkout screen:
    //   total = ticket price + RM1.00 FPX gateway fee + RM1.50 JomBola player fee
    const toyyibPayFee = 1.0;
    const jombolaPlayerFee = 1.5;
    const totalAmount = price + toyyibPayFee + jombolaPlayerFee;
    const amountInCents = Math.round(totalAmount * 100);

    // Look the secret up leniently (exact name first, then any case variation).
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

    const secretKey = envVar("TOYYIBPAY_SECRET_KEY");
    const categoryCode = envVar("TOYYIBPAY_CATEGORY_CODE");

    const form = new URLSearchParams({
      userSecretKey: secretKey,
      categoryCode: categoryCode,
      billName: "JomBola Match Ticket",
      billDescription: `Payment for ${team} - ${position}`,
      billPriceSetting: "1",
      billPayorInfo: "1",
      billAmount: String(amountInCents),
      billReturnUrl: "https://jombola.com/success",
      billCallbackUrl: `${supabaseUrl}/functions/v1/toyyibpay-callback`,
      billExternalReferenceNo: String(matchId),
      billTo: playerName || "JomBola Player",
      billEmail: playerEmail || userData.user.email || "",
      billPhone: "0123456789",
    });

    const baseUrl = (envVar("TOYYIBPAY_BASE_URL") || "https://dev.toyyibpay.com")
      .replace(/\/+$/, "");
    const res = await fetch(`${baseUrl}/index.php/api/createBill`, {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: form.toString(),
    });
    const data = await res.json();

    // ToyyibPay returns [{ BillCode: "..." }] on success, { msg: "..." } on error
    const billCode = Array.isArray(data) ? data[0]?.BillCode : undefined;
    if (!billCode) {
      return json({
        error: "ToyyibPay refused to create the bill",
        detail: data,
      }, 502);
    }

    const { error: insertError } = await admin.from("payments").insert({
      bill_code: billCode,
      match_id: matchId,
      user_id: userData.user.id,
      team,
      position,
      amount: amountInCents / 100,
      status: "pending",
    });
    if (insertError) {
      return json({
        error: "PAYMENT LEDGER INSERT FAILED",
        detail: insertError.message,
      }, 500);
    }

    return json({ billCode, billUrl: `${baseUrl}/${billCode}` });
  } catch (err) {
    return json({ error: String(err) }, 500);
  }
});
