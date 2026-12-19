# Matchday UI sweep — worker guide

The app was restyled once to a loud direction ("Volt": dark gradients, glow,
pitch-line texture, giant italic watermarks). It read as decorative AI-slop.
**Matchday** replaces it in place: same widget/theme names (`Ui`, `Ui*` from
`lib/theme/ui.dart` and `lib/widgets/ui.dart`) — already retokened — but the
look is now **flat, quiet, functional**. Your job is the per-screen sweep:
strip the leftover decoration, tighten spacing, fix copy case, and add the
real edge states.

Reference board: `~/share/jombola_ui_v3.html` (open in a browser: `file:///home/feeq/share/jombola_ui_v3.html`).
Read `lib/theme/ui.dart` and `lib/widgets/ui.dart` before editing.

## The direction in one paragraph

Flat near-black `#0E0F11` canvas, flat `#17181C` surfaces separated by 1px
`#2A2C33` hairlines, one signal orange `#FF4D1F` reserved for **primary actions
and live**, Inter Tight 700 for headings/prices/scores (sentence case, negative
tracking, never italic), Inter for everything else. No gradients, no shadows,
no glows, no blur, no textures, no watermarks, no giant decorative numerals.
Radii: card 14 · control 10 · pill only for chips/tags. Page padding 16,
section gaps 20–24, row padding 11–14.

## Hard rules (all workers)

1. Edit **only your assigned files**. Never touch `pubspec.yaml`,
   `lib/theme/**`, `lib/widgets/**`, `lib/main.dart`, `lib/data/**`,
   `lib/models/**`, `lib/services/**`, or another worker's screens.
2. Colours only from `Ui.*` (`Ui.canvas surface surface2 ink muted dim volt
   onVolt heatDim heatTint squadBlue squadBlueTint squadBlueDim squadOrange
   squadOrangeTint green greenDim red redDim hairline hairlineStrong`).
   No raw `Color(0x…)` literals left in your screens except pure transparent.
   Any leftover translucent-accent decor colours like `0x14D9FF3F` /
   `0x12D9FF3F` / `0x1FD9FF3F` / `0x09D9FF3F` (old lime watermark/glow) must go.
3. **Remove decoration**: delete `watermark:` args (the param still exists but
   is ignored), delete any Stack + giant translucent `Text` watermarks
   (`Ui.display(size: 100+)` with low-opacity colours), delete `BoxShadow`,
   `LinearGradient`/`RadialGradient` backgrounds, `BackdropFilter`, `ImageFilter`,
   dashed/textured patterns, and decorative circles. If a card ends up empty
   without its watermark, remove the card.
4. **Sizes**: page headline `UiTitle` ≤ 26 (use 24 for standard pages), card
   title 17–19, row title 14–15. Prices ≤ 20–22 (`UiNumber(..., size: 18..22)`).
   Scoreboard numerals may be 44. Body 13, secondary 12, meta 11. No 40–60px
   display text anywhere except the scoreboard score.
5. **Copy**: headings/labels/buttons are **sentence case** as written in source
   — `UiTitle`, `UiButton`, `UiChip`, `UiTag`, `UiEyebrow` no longer force
   uppercase. Convert old ALL-CAPS strings to sentence case (e.g. `'THE FEED'`
   → `'Near you'`, `'JOIN MATCH'` → `'Join match'`, `'CHECKED IN'` →
   `'Checked in'`, `'ARENA KL'` → `'JomBola Arena KL'`). Keep snackbar/dialog
   meaning, keep everything else identical.
6. **Spacing**: page horizontal padding 16 (not 20+); gaps between sections
   20–24; inside cards 12–14; list rows 11–14 vertical; bottom CTA bar with a
   1px top hairline (`Ui.hairline`). Tighten any padding > 24.
7. **Components** (already retokened): `UiButton` (radius 10, 48px, primary =
   orange for THE one main action, ghost = outline, dark = raised fill; `arrow:
   true` adds → icon), `UiChip` (selected = ink fill), `UiTag` (22px, radius 6:
   `volt` = green success "Checked in/Approved/Paid", `orange` = pending/unpaid,
   `live`, `red` = full/failed, `blue` = squad blue, `neutral`), `UiCard`
   (flat surface radius 14), `UiPanel` (flat inner radius 10), `UiAvatar`,
   `UiProgress` (4px, `accent: true` only for the next-match fill),
   `UiSectionHeader`, `UiField`, `UiDock` (flat bar), `UiSegmented`,
   `UiSkeleton`, `UiErrorBanner`, `UiEmptyState`.
8. **New state widgets you should use** (in `lib/widgets/ui.dart`):
   - `UiSkeleton(width:, height:)` — flat pulsing block for loading states.
   - `UiErrorBanner(message:, detail:, onRetry:)` — inline load-failure banner.
   - `UiEmptyState(title:, message:, actionLabel:, onAction:)` — empty lists.
   - `UiSegmented<T>(options:, value:, labelOf:, onChanged:)` — squad / position
     pickers (replaces horizontal chip rows where a 2–4 option exclusive choice
     is made).
9. **Preserve 100% of logic**: stream builders, repositories, navigation args,
   auth, snackbar triggers, data keys, pull-to-refresh, geolocator, QR scanner,
   payment flow. Only restyle + add presentational state handling around the
   existing async states (if the screen already tracks loading/error bools,
   render the skeleton/error banner from them; if a `FutureBuilder`/stream has
   `snapshot.hasError`, show `UiErrorBanner` with a retry that re-triggers the
   existing load method instead of only a SnackBar).
10. Verify: `~/development/flutter/bin/flutter pub get` (copy `.env` from
    `/home/feeq/share/projects/FYP/.env` into the worktree first),
    `~/development/flutter/bin/dart analyze <your files>` → 0 errors, 0 warnings
    (pre-existing `material.dart deprecated` / `use_build_context_synchronously`
    / `library_private_types_in_public_api` infos are fine).

## Per-screen intent

### Player group
- **player_home_screen** — top row: left `UiEyebrow('Kuala Lumpur · 2.4 km')`
  + `UiTitle('Near you', size: 24)`; right `UiIconButton(bell, badge)` +
  `UiAvatar`. Filter `UiChip` row (All dates / 5v5 / 9v9 / Open slots).
  "Next up" = the **one** `UiCard` on the page: header row `ui.eyebrow('Next
  up · Sat 20 Dec · 8:00 PM')` + tag (`Live`/`Open` or red `Full`), arena
  `UiTitle(size: 19)`, meta `Ui.body(12, muted)` "5v5 · Kampung Baru · RM17 a
  player", `UiProgress(joined/total, accent: true)` (red fill when full), footer
  row: avatars stack + "2 joined · 12 slots left" + `UiButton('Join match')`
  (height 40, expand: false) — disabled "Match full" when full; if the user is
  already in this match show green tag `You're in` + quiet "View ticket".
  Other matches = hairline list rows under a small `UiEyebrow('Later this
  week')`: date column (day `UiNumber(size: 20)` + month `11px muted`), middle
  arena + "Sun 9:00 PM · 9v9 · 1 joined", right price `UiNumber(size: 15)` +
  "23 left" / red "Full". **States**: loading → 3 skeleton rows inside the
  list container; error → `UiErrorBanner('Couldn't load matches', detail:'Check
  your connection and try again.', onRetry: reload)`; empty → `UiEmptyState(
  'No matches on {date}', 'Nothing open near you for this filter. Try another
  date.', actionLabel: 'Show all dates', onAction: resets date filter)`.
  Remove "CALIBRATING RADAR…" copy → skeleton list.
- **game_details_screen** — back + `UiTitle('Match details', 15)` header row
  (no hero gradient, no watermark): `UiTitle(arena, 24)`, meta line
  "Kampung Baru · Sat 20 Dec 2026 · 8:00–9:00 PM". Facts list = hairline rows
  (`label muted` left, value ink right): Price per player · Slots (`2 / 14
  filled`) · Format · Facilities. Squad sections: `UiSectionHeader('Squad
  Blue', trailing: '1 / 7')` in `squadBlueTint`, rows with avatar + name +
  "Attacker · checked in" + `UiTag('Checked in', volt)` / `Joined` neutral, open
  slot = ghost avatar + "Open slot" + role. Sticky bottom bar with hairline
  top: "Total with fees (FPX RM1 + fee RM1.50)" + `UiNumber(total, 18)` then
  primary `UiButton('Join as defender')`. If full → disabled `Match full`; if
  already joined → `You're in` + ghost `View ticket`. Preserve join/checkout
  navigation exactly.
- **payment_checkout_screen** — header back + `UiTitle('Confirm & pay', 15)` +
  trailing `Step 2 of 3` tiny. Match summary text lines. Squad picker =
  `UiSegmented` (Squad Blue / Squad Orange); position picker = `UiSegmented`
  with short labels ATT/MID/DEF/GK. Summary = `UiCard(padding: EdgeInsets.
  symmetric(vertical: 4, horizontal: 14))` with hairline rows: Match ticket,
  FPX gateway, JomBola fee, then Total row (bold, `UiNumber(size: 18)`).
  Before the pay button: inline payment error (from `createBill` failure) in a
  red-tinted box like the board's `.inline-err` (build with `Ui.redDim` bg,
  `Ui.red` border, 12px text, radius 10). Pay button `UiButton('Proceed to
  payment', height: 52, busy: _processing)` + tiny centered note "FPX · DuitNow
  QR · You'll be redirected to ToyyibPay". Keep `PaymentRepository.createBill`
  and navigation to the webview screen unchanged.
- **my_bookings_screen / notifications_screen / stats_screen /
  review_players_screen / post_match_rating_screen / upgrade_to_owner_screen /
  profile_screen** — same language: flat lists with hairlines, sentence-case
  headers, no stat-tile bento with giant numbers (stats: compact label/value
  rows or a 2-col grid of flat `UiPanel`s with 20px numbers), statuses as
  `UiTag`s, star/rating selectors as accent icons (`Ui.volt` for selected stars,
  `Ui.hairlineStrong` for empty), forms with `UiField` + labels, primary
  `UiButton`. Add empty states (`UiEmptyState`) where lists can be empty and
  skeletons where a loading spinner used to be a bare `CircularProgressIndicator`
  centred in a card.

### Entry + Owner group
- **login_screen** — Matchday Entry: `UiLogoMark` + wordmark "JomBola"
  (`UiTitle(size: 16)`); 36px below, `UiTitle('Find a game\ntonight.', 26)` +
  `Ui.body(13, muted)` "Book a futsal pitch, join an open squad, pay in the
  app."; labelled fields (12px muted label above each `UiField`), primary
  `UiButton('Log in')`, quiet `UiButton('Forgot password?', variant: ghost?)`
  → use `TextButton` styled `Ui.muted`; footer: "New here? Create a player
  account" (tappable) + tiny "Secured by Supabase · Payments by ToyyibPay".
  Keep auth calls and role routing identical.
- **register_screen** — same form system, sentence-case labels, primary
  "Create account", secondary link back to login.
- **splash_screen** — flat canvas, centered `UiLogoMark(size: 40)` +
  `UiTitle('JomBola', 20)`, small ink `CircularProgressIndicator(strokeWidth:
  2)`; keep routing logic untouched.
- **owner_dashboard** — when owner has no arena/fields (the demo state shows
  0): render `UiEmptyState('No arena linked yet', 'Add your venue to start
  publishing matches and taking bookings.', actionLabel: 'Add arena',
  onAction: → existing add-field route)`. When data exists: eyebrow with
  business name, `UiTitle(arena, 24)`, `UiTag('Approved', volt)`; revenue +
  matches as two flat `UiPanel` label/value blocks (label 11 muted, value
  `UiNumber(20)`, no glow fill); "Next match" `UiCard` with progress; actions
  as a simple hairline list (Create game / Manage games / Stats / Staff
  portal) instead of a bento tile grid; recent payouts as rows with tags.
- **manage_games_screen** — flat match rows (date col, title, meta, joined/
  total progress, payout tag, actions in an overflow or row of small ghost
  buttons); edit price dialog keeps logic (dark flat via theme); empty state
  "No matches yet" + Create game.
- **create_game_screen / add_field_screen / owner_apply_screen** — flat forms:
  labels above `UiField`s, `UiSegmented` for format where applicable, date/time
  as hairline tap rows, primary button at bottom (with busy state if a submit
  bool exists). Remove decorative side blocks/watermarks.
- **owner_stats_screen** — replace any big-number tiles with labelled rows;
  fill-rate `UiProgress`; no watermark percentages.
- **owner/map_picker_screen** — keep the map widget as-is; restyle header
  (back + title + Save primary button) to the flat bar.

### Staff group
- **staff_dashboard** — eyebrow `Staff · {date}`, `UiTitle('Ground control',
  24)`; date filter as `UiChip`s (Today / Tomorrow / All scheduled); matches as
  hairline rows or flat `UiCard`s: date block, arena, "8:00 PM · 5v5 · 2 / 14
  joined", progress, tag (`Live` / `Open` / neutral `Ended`), trailing
  `UiButton('Open', variant: ghost, height: 36, expand: false)`. Empty state:
  `UiEmptyState('No matches today', 'Nothing scheduled for this day. Check all
  scheduled matches.', actionLabel: 'All scheduled', onAction: → switch filter)`.
  Loading skeleton rows; error banner if stream errors.
- **match_tracker_screen** — header back + `UiTitle('Ground control', 15)` +
  `UiTag('Live', live)`; meta "JomBola Arena KL · Sat 20 Dec · 8:00 PM". Score
  block: hairline top/bottom rows, two sides (`Squad Blue` / `Squad Orange`
  labels in squad tints, `UiNumber(score, 44)`), centre clock "48′ / 2nd half"
  (keep real minute/half state). Check-in: `UiSectionHeader('Check-in',
  trailing: '1 of 3 in')` + rows avatar / name + "Attacker · Squad Blue" /
  26px circle toggle (checked = `Ui.green` fill + white check, unchecked =
  hairline circle); tapping calls the existing toggle. Buttons row:
  `UiButton('Scan QR', variant: ghost, height: 40)` + `UiButton('Open
  tracker', variant: ghost, height: 40)`; bottom `UiButton('Finalize match')`.
  Tracker tab: flat stat buttons (score +/- etc.) in a `UiPanel` grid; keep all
  stat logic. Remove the 'VS' watermark card. QR scanner sub-screen: flat black
  camera, top close icon, result banner `UiPanel`.
- **boarding_pass_screen** — flat `UiCard` ticket: eyebrow "Boarding pass",
  player name `UiTitle(19)`, rows (Arena · Date · Position · Squad with squad
  tag), hairline divider, QR (`QrImageView` stays) on white? keep dark with ink
  modules if already; CTA ghost "Share"/"Save" only if existed. Remove the
  `watermark` local variable.

### Admin group
- **hq_dashboard_screen** — `UiEyebrow('Admin')` + `UiTitle('Overview', 24)`;
  KPI band = one `UiPanel` split by vertical hairlines with 3 cells (label 11
  muted, value `UiNumber(20)`), pending count value in `Ui.volt`; "Field
  approvals" list rows (name, "Owner · Area", `UiTag('Pending', orange)`,
  `UiButton('Approve')` + ghost `Reject` height 40); "Broadcast" flat card:
  title + message `UiField`s, `UiButton('Send broadcast', height: 44)`; users
  list rows with avatar, role tag, ban switch (theme handles colour). Tabs
  (if present) as `UiChip` row with selected state. Keep every repository/
  notification call and ban/approve/reject flow identical.
- **admin_web_dashboard** — apply the same flat language to the web layout
  (desktop two-column ok): flat sidebar with hairline right border, active nav
  item = ink text + 2px accent left bar optional? — use subtle `surface2` fill
  + ink text; content header, KPI row of flat `UiPanel`s, broadcast composer
  `UiCard`, approvals/payout lists as hairline rows; keep `kIsWeb` logic.
- **admin_player_review_screen** — `UiTitle('Tribunal', 24)` header; report
  rows: reported user + reporter meta, rating `UiNumber(18, color red if ≤2
  else ink)`, reason text 13px, actions `UiButton('Warn', variant: ghost,
  height: 36)`, `UiButton('Suspend', variant: ghost? use primary for the
  destructive? keep 'Suspend' dark)`, 'Dismiss' quiet — strings 'WARN'/
  'SUSPEND'/'DISMISS' passed to `ReviewRepository.resolveReport` stay exact.
- **admin_payout_screen** — payout rows as flat list: owner/arena, period,
  `UiNumber('RM xx.xx', 18)`, status tag, `UiButton('Mark paid', height: 36,
  expand: false)`; keep repository calls.
- **admin_home_screen** — leave functional if placeholder; just ensure it
  compiles with the theme.

## Report back
Per file: decoration removed, spacing/size changes, copy case changes, edge
states added, anything left due to logic constraints; final analyzer result.
