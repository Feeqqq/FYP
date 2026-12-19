-- ============================================================================
-- JomBola — Supabase schema (replaces the Firebase/Firestore data model)
-- Run this in Supabase Dashboard -> SQL Editor -> New query -> Run.
-- Safe to re-run: every statement is idempotent.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Helpers
-- ---------------------------------------------------------------------------
create extension if not exists pgcrypto;

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

-- ---------------------------------------------------------------------------
-- 2. Tables
-- ---------------------------------------------------------------------------

-- profiles = the old Firestore `users` collection (doc id = auth user id)
create table if not exists public.profiles (
  id                 uuid primary key references auth.users (id) on delete cascade,
  email              text not null,
  role               text not null default 'player'
                     check (role in ('player', 'field_owner', 'admin', 'staff')),
  is_approved        boolean not null default true,
  business_name      text,
  display_name       text,
  preferred_position text,
  contact_number     text,
  is_banned          boolean not null default false,
  account_status     text not null default 'active',
  warnings_count     integer not null default 0,
  fcm_token          text,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

create unique index if not exists profiles_email_key on public.profiles (lower(email));

-- fields = the old `fields` collection (futsal arenas owned by field_owners)
create table if not exists public.fields (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid references public.profiles (id) on delete cascade,
  owner_email text,
  field_name  text not null,
  location    text,
  map_link    text,
  latitude    double precision,
  longitude   double precision,
  facilities  jsonb not null default '[]'::jsonb,
  is_approved boolean not null default false,
  approved_at timestamptz,
  approved_by text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create index if not exists fields_owner_idx on public.fields (owner_id);
create index if not exists fields_pending_idx on public.fields (is_approved);

-- matches = the old `matches` collection
create table if not exists public.matches (
  id                 uuid primary key default gen_random_uuid(),
  field_id           uuid references public.fields (id) on delete set null,
  field_name         text,
  owner_id           uuid references public.profiles (id) on delete set null,
  location           text,
  map_link           text,
  facilities         jsonb not null default '[]'::jsonb,
  latitude           double precision,
  longitude          double precision,
  date               text,
  time               text,
  price_per_player   numeric not null default 0,
  match_format       text,
  total_slots        integer not null default 10,
  position_caps      jsonb not null default '{}'::jsonb,
  joined_players     jsonb not null default '[]'::jsonb,
  checked_in_emails  text[] not null default '{}',
  rated_by_emails    text[] not null default '{}',
  is_ended           boolean not null default false,
  payout_status      text not null default 'unpaid',
  payout_date        timestamptz,
  match_stats        jsonb,
  blue_score         integer not null default 0,
  orange_score       integer not null default 0,
  winner             text,
  financials         jsonb not null default '{}'::jsonb,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

create index if not exists matches_owner_idx on public.matches (owner_id);
create index if not exists matches_field_idx on public.matches (field_id);
create index if not exists matches_created_idx on public.matches (created_at);

-- notifications = old users/{uid}/notifications subcollection, flattened
create table if not exists public.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles (id) on delete cascade,
  type       text not null default 'SYSTEM',
  title      text not null,
  message    text not null,
  is_read    boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists notifications_user_idx on public.notifications (user_id, created_at desc);

-- reviews = post-match teammate ratings (old `reviews` collection)
create table if not exists public.reviews (
  id             uuid primary key default gen_random_uuid(),
  match_id       uuid,
  reviewer_email text,
  target_email   text,
  stars          integer not null default 0,
  comment        text,
  created_at     timestamptz not null default now()
);

create index if not exists reviews_target_idx on public.reviews (target_email);

-- player_reviews = old `player_reviews` collection (review screen)
create table if not exists public.player_reviews (
  id          uuid primary key default gen_random_uuid(),
  reviewer_id uuid,
  reviewee_id uuid,
  game_id     uuid,
  rating      integer not null default 0,
  comment     text,
  created_at  timestamptz not null default now()
);

-- player_reports = moderation queue (old `player_reports` collection)
create table if not exists public.player_reports (
  id                  uuid primary key default gen_random_uuid(),
  status              text not null default 'pending',
  rating              integer,
  reported_user_email text,
  reported_user_id    text,
  reason              text,
  match_field_name    text,
  resolution          text,
  resolved_at         timestamptz,
  created_at          timestamptz not null default now()
);

-- broadcasts = admin global announcements (old `broadcasts` collection)
create table if not exists public.broadcasts (
  id         uuid primary key default gen_random_uuid(),
  title      text not null,
  message    text not null,
  sent_by    text,
  created_at timestamptz not null default now()
);

-- payments = ToyyibPay bill ledger (written by the Edge Functions)
create table if not exists public.payments (
  id         uuid primary key default gen_random_uuid(),
  bill_code  text unique,
  match_id   uuid references public.matches (id) on delete set null,
  user_id    uuid references public.profiles (id) on delete set null,
  team       text,
  position   text,
  amount     numeric,
  status     text not null default 'pending',
  ref_no     text,
  paid_at    timestamptz,
  created_at timestamptz not null default now()
);

-- updated_at triggers
drop trigger if exists profiles_touch on public.profiles;
create trigger profiles_touch before update on public.profiles
  for each row execute function public.set_updated_at();

drop trigger if exists fields_touch on public.fields;
create trigger fields_touch before update on public.fields
  for each row execute function public.set_updated_at();

drop trigger if exists matches_touch on public.matches;
create trigger matches_touch before update on public.matches
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- 2b. Role helpers (must come AFTER the tables: Postgres validates SQL
--     function bodies at creation time, so profiles/fields must exist first)
-- ---------------------------------------------------------------------------

-- Role of the calling user (security definer so RLS policies can read profiles
-- without recursing into profiles' own RLS).
create or replace function public.current_role()
returns text language sql stable security definer set search_path = public as $$
  select coalesce((select role from public.profiles where id = auth.uid()), 'player');
$$;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select public.current_role() = 'admin';
$$;

create or replace function public.is_staff()
returns boolean language sql stable security definer set search_path = public as $$
  select public.current_role() in ('admin', 'staff');
$$;

-- ---------------------------------------------------------------------------
-- 2c. Privilege / approval / payout guard triggers
-- ---------------------------------------------------------------------------

-- Prevent non-admins from escalating privileges or clearing moderation flags.
-- Only allow the self-service transition 'player' -> 'field_owner', forcing
-- is_approved = false so HQ admin still has to approve the owner account.
create or replace function public.guard_profile_privileges()
returns trigger language plpgsql as $$
begin
  -- auth.uid() is null for direct SQL (SQL Editor / service role): allow, so
  -- bootstrapping admins and manual moderation still works.
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;

  new.is_banned := old.is_banned;
  new.account_status := old.account_status;
  new.warnings_count := old.warnings_count;

  if new.role is distinct from old.role then
    if old.role = 'player' and new.role = 'field_owner' then
      new.is_approved := false;
    else
      raise exception 'ROLE CHANGE NOT ALLOWED';
    end if;
  else
    new.is_approved := old.is_approved;
  end if;

  return new;
end $$;

drop trigger if exists guard_profiles_privileges on public.profiles;
create trigger guard_profiles_privileges before update on public.profiles
  for each row execute function public.guard_profile_privileges();

-- Prevent field owners from self-approving their own fields.
create or replace function public.guard_field_approval()
returns trigger language plpgsql as $$
begin
  if auth.uid() is not null and not public.is_admin() then
    new.is_approved := old.is_approved;
    new.approved_at := old.approved_at;
    new.approved_by := old.approved_by;
  end if;
  return new;
end $$;

drop trigger if exists guard_field_approval on public.fields;
create trigger guard_field_approval before update on public.fields
  for each row execute function public.guard_field_approval();

-- Prevent non-staff/non-admins from modifying payout state or ending matches
-- directly. Do NOT guard financials or joined_players here because the
-- security-definer join_match RPC updates them as the calling player.
-- finalize_match sets the transaction-local GUC `jombola.allow_finalize` so
-- match owners can still finalize their own matches via the RPC.
create or replace function public.guard_match_payouts()
returns trigger language plpgsql as $$
begin
  if auth.uid() is not null and not (public.is_admin() or public.is_staff()) then
    new.payout_status := old.payout_status;
    new.payout_date := old.payout_date;
    if current_setting('jombola.allow_finalize', true) is distinct from 'true' then
      new.is_ended := old.is_ended;
    end if;
  end if;
  return new;
end $$;

drop trigger if exists guard_match_payouts on public.matches;
create trigger guard_match_payouts before update on public.matches
  for each row execute function public.guard_match_payouts();

-- ---------------------------------------------------------------------------
-- 3. Auto-create a profile when an auth user is created
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email, role, is_approved)
  values (
    new.id,
    coalesce(new.email, ''),
    'player',
    true
  )
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- 4. RPCs (the atomic operations Firebase used to give us for free)
-- ---------------------------------------------------------------------------

-- Player joins a match after a successful ticket payment.
create or replace function public.join_match(
  p_match_id uuid,
  p_email text,
  p_name text,
  p_position text,
  p_team text,
  p_price numeric,
  p_owner_fee numeric,
  p_jombola_profit numeric
) returns void language plpgsql security definer set search_path = public as $$
declare
  v_match public.matches%rowtype;
  v_joined jsonb;
  v_fin jsonb;
  v_profit numeric;
begin
  if auth.uid() is null then
    raise exception 'NOT AUTHENTICATED';
  end if;
  if not exists (
    select 1 from public.profiles
     where id = auth.uid() and lower(email) = lower(p_email)
  ) then
    raise exception 'NOT AUTHORIZED';
  end if;

  select * into v_match from public.matches where id = p_match_id for update;
  if not found then
    raise exception 'MATCH NOT FOUND';
  end if;

  v_joined := coalesce(v_match.joined_players, '[]'::jsonb);
  if exists (select 1 from jsonb_array_elements(v_joined) p where p ->> 'email' = p_email) then
    raise exception 'ALREADY JOINED';
  end if;
  if jsonb_array_length(v_joined) >= v_match.total_slots then
    raise exception 'MATCH FULL';
  end if;

  v_fin := coalesce(v_match.financials, '{}'::jsonb);
  v_profit := coalesce((v_fin ->> 'total_jombola_profit')::numeric, 0) + p_jombola_profit;

  update public.matches
     set joined_players = v_joined || jsonb_build_array(jsonb_build_object(
           'email', p_email, 'name', p_name, 'position', p_position, 'team', p_team)),
         financials = v_fin
           || jsonb_build_object(
                'total_players_joined',   coalesce((v_fin ->> 'total_players_joined')::numeric, 0) + 1,
                'total_payable_to_owner', coalesce((v_fin ->> 'total_payable_to_owner')::numeric, 0) + greatest(p_price - p_owner_fee, 0),
                'total_jombola_profit',   v_profit,
                'price_per_player',       p_price,
                'owner_platform_fee',     p_owner_fee),
         payout_status = 'unpaid'
   where id = p_match_id;

  insert into public.notifications (user_id, type, title, message)
  select id, 'PAYMENT', 'TICKET SECURED',
         'You have officially been drafted into ' || p_team || ' as ' || p_position || '. See you on the pitch.'
    from public.profiles where lower(email) = lower(p_email) limit 1;
end $$;

-- Staff or match owner toggles a player's check-in state.
create or replace function public.set_checkin(
  p_match_id uuid, p_email text, p_checked_in boolean
) returns void language plpgsql security definer set search_path = public as $$
begin
  if not (
    public.is_staff()
    or exists (
      select 1 from public.matches m
       where m.id = p_match_id and m.owner_id = auth.uid()
    )
  ) then
    raise exception 'NOT AUTHORIZED';
  end if;
  if p_checked_in then
    update public.matches
       set checked_in_emails = array_append(
             array(select unnest(checked_in_emails) except select p_email), p_email)
     where id = p_match_id;
  else
    update public.matches
       set checked_in_emails = array_remove(checked_in_emails, p_email)
     where id = p_match_id;
  end if;
end $$;

-- Staff or match owner finalizes a match (scores + winner + isEnded).
create or replace function public.finalize_match(
  p_match_id uuid, p_match_stats jsonb, p_blue_score integer, p_orange_score integer, p_winner text
) returns void language plpgsql security definer set search_path = public as $$
begin
  if not (
    public.is_staff()
    or exists (
      select 1 from public.matches m
       where m.id = p_match_id and m.owner_id = auth.uid()
    )
  ) then
    raise exception 'NOT AUTHORIZED';
  end if;
  perform set_config('jombola.allow_finalize', 'true', true);
  update public.matches
     set match_stats = p_match_stats,
         blue_score = p_blue_score,
         orange_score = p_orange_score,
         winner = p_winner,
         is_ended = true
   where id = p_match_id;
  perform set_config('jombola.allow_finalize', 'false', true);
end $$;

-- Player submits post-match ratings for every teammate/opponent in one shot.
-- p_ratings / p_comments are keyed by target email. Stars <= 2 also queues a
-- moderation report (the old "TRIBUNAL TRIGGER").
create or replace function public.submit_ratings(
  p_match_id uuid,
  p_reviewer_email text,
  p_ratings jsonb,
  p_comments jsonb default '{}'::jsonb
) returns void language plpgsql security definer set search_path = public as $$
declare
  v_match public.matches%rowtype;
  v_target text;
  v_stars integer;
  v_comment text;
  v_reported_user_id text;
begin
  if auth.uid() is null then
    raise exception 'NOT AUTHENTICATED';
  end if;
  if not exists (
    select 1 from public.profiles
     where id = auth.uid()
       and lower(trim(email)) = lower(trim(coalesce(p_reviewer_email, '')))
  ) then
    raise exception 'NOT AUTHORIZED';
  end if;

  select * into v_match from public.matches where id = p_match_id for update;
  if not found then
    raise exception 'MATCH NOT FOUND';
  end if;

  if not exists (
    select 1 from jsonb_array_elements(coalesce(v_match.joined_players, '[]'::jsonb)) p
     where lower(trim(p ->> 'email')) = lower(trim(p_reviewer_email))
  ) then
    raise exception 'NOT A PLAYER IN THIS MATCH';
  end if;

  if exists (
    select 1 from unnest(coalesce(v_match.rated_by_emails, '{}'::text[])) e
     where lower(trim(e)) = lower(trim(p_reviewer_email))
  ) then
    raise exception 'ALREADY RATED';
  end if;

  for v_target in select jsonb_object_keys(p_ratings) loop
    v_stars := (p_ratings ->> v_target)::integer;
    if v_stars is null or v_stars < 1 or v_stars > 5 then
      raise exception 'INVALID RATING';
    end if;
    v_comment := nullif(p_comments ->> v_target, '');

    insert into public.reviews (match_id, reviewer_email, target_email, stars, comment)
    values (p_match_id, p_reviewer_email, v_target, v_stars, v_comment);

    if v_stars <= 2 then
      select id::text into v_reported_user_id
        from public.profiles
       where lower(email) = lower(v_target)
       limit 1;

      insert into public.player_reports
        (status, rating, reported_user_email, reported_user_id, reason, match_field_name)
      values
        ('pending', v_stars, v_target, v_reported_user_id,
         coalesce(v_comment, 'Poor sportsmanship rating received.'),
         coalesce(v_match.field_name, 'JomBola Arena'));
    end if;
  end loop;

  update public.matches
     set rated_by_emails = array_append(
           array(select unnest(rated_by_emails) except select p_reviewer_email), p_reviewer_email)
   where id = p_match_id;
end $$;

-- ---------------------------------------------------------------------------
-- 5. Realtime + RLS
-- ---------------------------------------------------------------------------
do $$ begin
  execute 'alter publication supabase_realtime add table public.profiles';
exception when duplicate_object then null; end $$;
do $$ begin
  execute 'alter publication supabase_realtime add table public.fields';
exception when duplicate_object then null; end $$;
do $$ begin
  execute 'alter publication supabase_realtime add table public.matches';
exception when duplicate_object then null; end $$;
do $$ begin
  execute 'alter publication supabase_realtime add table public.notifications';
exception when duplicate_object then null; end $$;
do $$ begin
  execute 'alter publication supabase_realtime add table public.player_reports';
exception when duplicate_object then null; end $$;

alter table public.profiles       replica identity full;
alter table public.fields         replica identity full;
alter table public.matches        replica identity full;
alter table public.notifications  replica identity full;
alter table public.player_reports replica identity full;

alter table public.profiles       enable row level security;
alter table public.fields         enable row level security;
alter table public.matches        enable row level security;
alter table public.notifications  enable row level security;
alter table public.reviews        enable row level security;
alter table public.player_reviews enable row level security;
alter table public.player_reports enable row level security;
alter table public.broadcasts     enable row level security;
alter table public.payments       enable row level security;

-- profiles -----------------------------------------------------------------
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles
  for select to authenticated using (true);

drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own on public.profiles
  for insert to authenticated
  with check (id = auth.uid() and role = 'player' and is_approved = true and is_banned = false);

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = auth.uid() or public.is_admin())
  with check (id = auth.uid() or public.is_admin());

-- fields -------------------------------------------------------------------
drop policy if exists fields_select on public.fields;
create policy fields_select on public.fields
  for select to authenticated using (true);

drop policy if exists fields_insert_own on public.fields;
create policy fields_insert_own on public.fields
  for insert to authenticated with check (owner_id = auth.uid() and is_approved = false);

drop policy if exists fields_update_own_or_admin on public.fields;
create policy fields_update_own_or_admin on public.fields
  for update to authenticated
  using (owner_id = auth.uid() or public.is_admin())
  with check (owner_id = auth.uid() or public.is_admin());

drop policy if exists fields_delete_own_or_admin on public.fields;
create policy fields_delete_own_or_admin on public.fields
  for delete to authenticated using (owner_id = auth.uid() or public.is_admin());

-- matches ------------------------------------------------------------------
drop policy if exists matches_select on public.matches;
create policy matches_select on public.matches
  for select to authenticated using (true);

drop policy if exists matches_insert_own on public.matches;
create policy matches_insert_own on public.matches
  for insert to authenticated with check (owner_id = auth.uid());

drop policy if exists matches_update on public.matches;
create policy matches_update on public.matches
  for update to authenticated
  using (owner_id = auth.uid() or public.is_staff())
  with check (owner_id = auth.uid() or public.is_staff());

drop policy if exists matches_delete on public.matches;
create policy matches_delete on public.matches
  for delete to authenticated using (owner_id = auth.uid() or public.is_admin());

-- notifications ------------------------------------------------------------
drop policy if exists notifications_select_own on public.notifications;
create policy notifications_select_own on public.notifications
  for select to authenticated using (user_id = auth.uid() or public.is_admin());

drop policy if exists notifications_insert on public.notifications;
create policy notifications_insert on public.notifications
  for insert to authenticated with check (true);

drop policy if exists notifications_update_own on public.notifications;
create policy notifications_update_own on public.notifications
  for update to authenticated
  using (user_id = auth.uid() or public.is_admin())
  with check (user_id = auth.uid() or public.is_admin());

-- reviews ------------------------------------------------------------------
drop policy if exists reviews_select on public.reviews;
create policy reviews_select on public.reviews
  for select to authenticated using (true);

drop policy if exists reviews_insert on public.reviews;
create policy reviews_insert on public.reviews
  for insert to authenticated with check (true);

-- player_reviews -----------------------------------------------------------
drop policy if exists player_reviews_select on public.player_reviews;
create policy player_reviews_select on public.player_reviews
  for select to authenticated using (true);

drop policy if exists player_reviews_insert on public.player_reviews;
create policy player_reviews_insert on public.player_reviews
  for insert to authenticated with check (true);

-- player_reports -----------------------------------------------------------
drop policy if exists player_reports_select_admin on public.player_reports;
create policy player_reports_select_admin on public.player_reports
  for select to authenticated using (public.is_admin() or public.is_staff());

drop policy if exists player_reports_insert on public.player_reports;
create policy player_reports_insert on public.player_reports
  for insert to authenticated with check (true);

drop policy if exists player_reports_update_admin on public.player_reports;
create policy player_reports_update_admin on public.player_reports
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

-- broadcasts ---------------------------------------------------------------
drop policy if exists broadcasts_select on public.broadcasts;
create policy broadcasts_select on public.broadcasts
  for select to authenticated using (true);

drop policy if exists broadcasts_insert_admin on public.broadcasts;
create policy broadcasts_insert_admin on public.broadcasts
  for insert to authenticated with check (public.is_admin());

-- payments -----------------------------------------------------------------
drop policy if exists payments_select_own_or_admin on public.payments;
create policy payments_select_own_or_admin on public.payments
  for select to authenticated using (user_id = auth.uid() or public.is_admin());

-- ---------------------------------------------------------------------------
-- 6. Seed an admin
--    After signing up once in the app with this email, run:
--      update public.profiles set role = 'admin' where email = 'you@example.com';
-- ---------------------------------------------------------------------------
