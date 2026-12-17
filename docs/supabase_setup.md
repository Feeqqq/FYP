# Supabase setup (one-time, ~10 minutes)

Everything in the app now points at Supabase. Do these steps in order, then
drop two values into `.env`.

## 1. Create the Supabase project (free)

1. Go to <https://supabase.com/dashboard> → **New project**.
2. Name it `jombola`, pick a region near you (e.g. Singapore), set a database
   password, plan **Free**.
3. Wait for provisioning (~1–2 min).

**Free plan limits (2026):** 2 active projects, 500 MB Postgres, 50,000 MAU
auth, 1 GB file storage, 5 GB egress, 500K Edge Function invocations / month,
$0. Caveat: a free project **pauses after 7 days with no activity** — open the
dashboard (or use the app) once a week, or click **Restore** if paused. For a
demo that is fine. Pro is $25/mo if you ever need always-on.

## 2. Create the schema

1. Dashboard → **SQL Editor** → **New query**.
2. Paste the entire contents of `supabase/schema.sql` → **Run**.
3. It creates: `profiles`, `fields`, `matches`, `notifications`, `reviews`,
   `player_reviews`, `player_reports`, `broadcasts`, `payments`; the
   `join_match` / `set_checkin` / `finalize_match` / `submit_ratings` RPCs;
   the `on_auth_user_created` trigger; realtime publication entries and RLS
   policies. It is idempotent (safe to re-run).

## 3. Turn off email confirmation (for the demo)

Dashboard → **Authentication** → **Sign In / Providers** → **Email** →
disable **Confirm email** → Save.

Without this, `signUp()` returns no session and the app shows
"Email confirmation is enabled…". (For production you'd turn it back on and
handle the confirm link — out of scope for the demo.)

## 4. Copy the client keys into `.env`

You need **two values** from the Supabase dashboard. Both are public keys —
they are meant to be inside a mobile app (RLS is what protects the data).

**Where to find them:** open your project on <https://supabase.com/dashboard> →
left sidebar **Project Settings** (gear icon) → **API Keys**, *or* click the
**Connect** button at the top of the project — it shows the Project URL and
publishable key ready to copy. (There is no separate "API" page any more; older
tutorials mention Settings → API — same values, new location.)

| Value in the dashboard | Looks like | Goes into `.env` as |
|---|---|---|
| **Project URL** | `https://abcdefghijklm.supabase.co` | `SUPABASE_URL=` |
| **Publishable key** — `sb_publishable_…` (new projects) **or** the legacy **anon** key — `eyJhbGciOi…` (older projects). Either works. |  | `SUPABASE_ANON_KEY=` |

**NOT** the **secret key** (`sb_secret_…`) or legacy **service_role** key
(`eyJ…` with `service_role` inside) — those bypass RLS and belong only in
Edge Function secrets (step 5). They must never be in `.env`.

**How to edit the file:** the repo already has a `.env` with both values empty
(created for you, gitignored). On the homelab:

```bash
nano ~/share/projects/FYP/.env
```

or from your Mac, open `~/share/projects/FYP/.env` in any text editor
(Taildrive shares this folder to your Mac). Final contents, two lines, no
quotes, no spaces around `=`:

```
SUPABASE_URL=https://abcdefghijklm.supabase.co
SUPABASE_ANON_KEY=sb_publishable_xxxxxxxxxxxxxxxxxxxx
```

**Check it worked:** run the app (`flutter run -d chrome` is fastest). You
should land on the **Login** screen. If you still see the black
"SUPABASE CONFIG MISSING" screen, `.env` is empty or the app wasn't restarted
after saving; a `SUPABASE_URL` typo gives a network error on login instead.

## 5. Deploy the ToyyibPay Edge Functions

ToyyibPay bill creation now runs server-side so the secret key stays out of
the app bundle. Two functions to deploy: **`create-bill`** (called by the app)
and **`toyyibpay-callback`** (called by ToyyibPay's servers).

### 5a. Add the two ToyyibPay secrets first

Dashboard → **Edge Functions** → **Secrets** (left sidebar, under Edge
Functions; direct URL: `https://supabase.com/dashboard/project/<ref>/functions/secrets`)
→ **Add new secret**, twice:

| Name | Value |
|---|---|
| `TOYYIBPAY_SECRET_KEY` | your ToyyibPay user secret key (sandbox or live, same one you used in the old `.env`) |
| `TOYYIBPAY_CATEGORY_CODE` | your ToyyibPay category code |

Do **not** add `SUPABASE_URL` / `SUPABASE_ANON_KEY` / `SUPABASE_SERVICE_ROLE_KEY`
— Supabase injects those automatically into every function.

### 5b. Deploy `create-bill` (Dashboard editor, no CLI)

1. Dashboard → **Edge Functions** → **Deploy a new function** → **Via Editor**.
2. Function name: `create-bill` (exact, lowercase, hyphen).
3. Select all the template code in the editor and replace it with the full
   contents of `supabase/functions/create-bill/index.ts` from the repo.
4. Click **Deploy function** and wait ~10–30 s for "success".
5. Leave **Verify JWT** ON for this one (it's called by a logged-in app user).

### 5c. Deploy `toyyibpay-callback`

1. Repeat: **Deploy a new function** → **Via Editor** → name
   `toyyibpay-callback`.
2. Replace the code with `supabase/functions/toyyibpay-callback/index.ts`.
3. Deploy.
4. **Turn "Verify JWT" OFF**: open the function → **Details** tab → toggle
   **Verify JWT** off. ToyyibPay's server POST has no Supabase JWT, so with
   this ON the callback gets a 401 and payments are never marked `paid`.

That toggle (or the CLI `--no-verify-jwt` flag) is the only "special" setting.

### 5d. CLI alternative (if you prefer)

```bash
cd ~/share/projects/FYP
supabase login                 # opens browser / paste an access token
supabase link --project-ref <project-ref>
supabase secrets set \
  TOYYIBPAY_SECRET_KEY=<your toyyibpay secret key> \
  TOYYIBPAY_CATEGORY_CODE=<your toyyibpay category code>
supabase functions deploy create-bill
supabase functions deploy toyyibpay-callback --no-verify-jwt
```

For the demo the ToyyibPay sandbox is used (`https://dev.toyyibpay.com`);
override with the secret `TOYYIBPAY_BASE_URL` when going live.

### 5e. How to know it worked

From the homelab (Hermes does this): a POST to
`.../functions/v1/create-bill` with no auth must return **401** (function
exists, JWT gate active), and a POST to `.../functions/v1/toyyibpay-callback`
with an empty body must return **400 "missing billcode"** (function exists and
is public) — instead of `404 NOT_FOUND`.

## 6. Make yourself admin

Sign up in the app once (any email), then in the SQL Editor run:

```sql
update public.profiles set role = 'admin' where email = 'you@example.com';
```

(Likewise `role = 'staff'` for match-tracker staff accounts. Field owners
become `field_owner` through the in-app "apply as owner" / field approval
flow.)

## 7. Run the app

```bash
cd ~/share/projects/FYP
flutter pub get
flutter run -d android      # or ios / chrome / macos
```

Android/iOS builds note:

- Package id is still `com.example.jombola_app` — fine for the demo, change
  it in `android/app/build.gradle.kts` before any store build.
- No `google-services.json` / `GoogleService-Info.plist` is needed anymore
  (they were deleted with the Firebase migration). If Xcode still references
  the old plist in the Runner target's Build Phases, remove that reference.
- Web works too: Supabase Auth persists sessions in the browser, realtime
  streams work over websockets. `flutter run -d chrome`.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Black screen "SUPABASE CONFIG MISSING" | `.env` missing or empty — step 4. |
| `Email confirmation is enabled…` on sign-up | Step 3. |
| Sign-in works but every list is empty | Schema not run (RLS on) — step 2. |
| Realtime lists don't update live | Re-run the realtime section of `schema.sql` (adds tables to `supabase_realtime`). |
| Checkout fails at "PROCEED TO TOYYIBPAY" | Edge Function `create-bill` not deployed or secrets missing — step 5. |
| Project stopped after a week | Supabase free plan paused it; click Restore in the dashboard. |
