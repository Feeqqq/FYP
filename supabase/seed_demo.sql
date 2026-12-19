-- ============================================================================
-- JomBola demo fixtures — roles
-- The six demo accounts already exist in auth.users (created via the Auth API);
-- run this once in the Supabase SQL Editor to give them their roles.
--
-- Login credentials for every account below:  password = JomBola2026!
--   admin@jombola.demo    -> admin (HQ dashboard / Admin web dashboard)
--   owner@jombola.demo    -> field_owner (approved) — JomBola Arena KL
--   staff@jombola.demo    -> staff (QR check-in + match tracker)
--   player@jombola.demo   -> player (ALI)
--   player2@jombola.demo  -> player (BUDI)
--   player3@jombola.demo  -> player (CHONG)
--
-- Safe to re-run. After running this, the field + matches are seeded via the
-- API using the owner/admin accounts.
-- ============================================================================

update public.profiles
   set role = 'admin'
 where email = 'admin@jombola.demo';

update public.profiles
   set role = 'field_owner',
       is_approved = true,
       business_name = 'JOMBOLA ARENA'
 where email = 'owner@jombola.demo';

update public.profiles
   set role = 'staff'
 where email = 'staff@jombola.demo';

update public.profiles
   set display_name = 'ALI', preferred_position = 'ATTACKER'
 where email = 'player@jombola.demo';

update public.profiles
   set display_name = 'BUDI', preferred_position = 'MIDFIELDER'
 where email = 'player2@jombola.demo';

update public.profiles
   set display_name = 'CHONG', preferred_position = 'DEFENDER'
 where email = 'player3@jombola.demo';

-- Verify:
-- select email, role, is_approved, display_name from public.profiles order by role, email;
