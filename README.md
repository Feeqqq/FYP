# JomBola (FYP)

Flutter app for futsal field booking and open-match games: players join
squads and pay per ticket (ToyyibPay FPX), owners run fields and matches,
staff check players in with QR and track live scores, admins approve fields,
moderate player reports and settle payouts. Targets Android + iOS, plus web.

Backend: **Supabase** (Postgres + Auth + Realtime + Edge Functions).
> Migrated off Firebase (Auth / Firestore / Cloud Functions) on branch
> `refactor/supabase`. See `docs/supabase_migration.md` for the architecture
> and `docs/supabase_setup.md` for the 10-minute project setup.

## Project layout

| Path | What |
|---|---|
| `lib/screens/` | Role-based UI: `player/`, `owner/`, `staff/`, `admin/`, shared screens |
| `lib/data/` | Repositories — the only layer that talks to Supabase |
| `lib/services/authentication_service.dart` | `AuthService` (Supabase Auth) |
| `lib/models/user_model.dart` | `JomBolaUser` profile model |
| `supabase/schema.sql` | Tables, RLS policies, RPCs, realtime publication |
| `supabase/functions/create-bill` | ToyyibPay bill creation (secret key server-side) |
| `supabase/functions/toyyibpay-callback` | Payment callback → `payments` ledger |
| `test/` | Unit tests (`flutter test`) |

## Setup

1. Do the steps in [`docs/supabase_setup.md`](docs/supabase_setup.md)
   (create project, run `supabase/schema.sql`, deploy functions, fill `.env`).
2. `flutter pub get`
3. `flutter run` (Android / iOS / Chrome / macOS)

## Roles

| Role | What they see |
|---|---|
| `player` | Battle Feed, match details, ticket checkout (ToyyibPay), boarding-pass QR, bookings, stats, teammate reviews, notifications |
| `field_owner` | Owner dashboard, add field (map picker, pending HQ approval), create/manage matches, stats |
| `staff` | Match list, QR check-in scanner, live match tracker, finalize scores |
| `admin` | HQ dashboard (field approvals, users, ban, broadcast) on mobile; web dashboard on `kIsWeb`; player report moderation; payouts |

Set your role after signing up (SQL Editor):

```sql
update public.profiles set role = 'admin' where email = 'you@example.com';
```

## Tests

```bash
flutter test
```

## Security notes

- ToyyibPay's **secret key lives only in Supabase Edge Function secrets** — it
  is no longer bundled in the app. `.env` may only contain `SUPABASE_URL`
  and `SUPABASE_ANON_KEY`, which are public by design and protected by RLS.
- All tables have Row Level Security enabled; writes that used to be
  client-side `FieldValue.increment` / `arrayUnion` / `FieldValue.batch`
  operations go through `security definer` RPCs (`join_match`,
  `set_checkin`, `finalize_match`, `submit_ratings`).
- Before any release: change the Android `applicationId` from
  `com.example.jombola_app` and turn Supabase email confirmation back on.
