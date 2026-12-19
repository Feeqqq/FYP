# Volt UI rollout — worker guide

Design direction: **VOLT** (dark gunmetal canvas, one electric accent, condensed
italic display type, big radii/pills). Concept board: `~/share/jombola_ui_v2.html`
(reference for layout/visual intent). Tokens & shared widgets live in:

- `lib/theme/volt.dart` — `Volt` class: colours, radii, text styles, `Volt.theme()`
- `lib/widgets/volt.dart` — shared widgets (use these, don't re-invent)

`main.dart` already applies `theme: Volt.theme()`.

## Hard rules for every worker

1. Edit **only the files assigned to you**. Never touch `pubspec.yaml`,
   `lib/theme/**`, `lib/widgets/**`, `lib/data/**`, `lib/models/**`,
   `lib/services/**`, `lib/main.dart`, or screens assigned to other workers.
2. **No new colours.** Only use `Volt.*` constants (or `Colors.transparent`).
   No `Colors.white`, `Colors.black`, `Color(0xFF…)` literals left in your
   screens — map them: canvas → `Volt.canvas`, white text → `Volt.ink`, grey →
   `Volt.muted`, yellow → `Volt.volt`, green → `Volt.green` (snackbars ok),
   orange → `Volt.heat`, blue → `Volt.squadBlue`.
3. **No square boxes.** Cards/panels use `VoltCard` (radius 28) or `VoltPanel`
   (radius 18). Buttons/chips/tags use `VoltButton` / `VoltChip` / `VoltTag`
   (pill). Kill old `BorderRadius.circular(12)` / black 3px borders / offset
   black shadows / neo-brutalist look.
4. Wrap each screen body in:
   `Scaffold(backgroundColor: Volt.canvas, body: VoltBackground(child: SafeArea(child: ...)))`
   (remove `AppBar`s where practical — build a custom header row instead with
   back `VoltIconButton(Icons.arrow_back, onTap: () => Navigator.pop(context))`
   and titles via `VoltTitle` / `VoltEyebrow`; if an AppBar is unavoidable, style
   it `backgroundColor: Colors.transparent, elevation: 0, foregroundColor: Volt.ink`).
5. **Preserve 100% of existing behaviour**: state, controllers, StreamBuilders,
   repository calls, navigation routes, arguments passed to the next screen,
   snackbar texts (you may keep the same copy; just restyle the SnackBar —
   the global `snackBarTheme` already handles colour/shape so you can use
   `SnackBar(content: Text(...), backgroundColor: Volt.volt/green/red)` with
   text colour `Volt.onVolt` when on volt).
   Do not rename repository methods or change data keys.
6. Typography: headlines / dates / prices / scores / section titles →
   `VoltTitle` / `VoltNumber` (Barlow Condensed italic, uppercase). Body and
   labels → `Volt.body(...)` via `Text(..., style: Volt.body(...))`.
   Never use `Theme.of(context).textTheme` big styles or Roboto defaults for
   headings.
7. Keep files compiling: `dart analyze <your files>` → 0 errors & 0 warnings
   (SDK-wide `material.dart deprecated` infos are fine and pre-existing).
   To analyze inside your worktree: `~/development/flutter/bin/flutter pub get`
   first (if it complains about a missing `.env` asset, copy it:
   `cp /home/feeq/share/projects/FYP/.env .` — gitignored).

## Volt API cheat-sheet

```dart
import '../theme/volt.dart';
import '../widgets/volt.dart'; // (adjust relative depth)

// colours: Volt.canvas surface surface2 ink muted volt voltDim heat heatDim
//          squadBlue squadBlueTint squadOrangeTint red green hairline hairlineStrong onVolt

VoltBackground(child: SafeArea(child: ...))          // page background + texture
VoltEyebrow('PLAYER · ALI')                          // 10px wide-tracked uppercase volt
VoltTitle('THE FEED', size: 38)                      // 38 lg · 56 xl · 27 md · 20 sm · 16 section
VoltNumber('RM17', size: 34)                         // italic tabular numbers
VoltButton('JOIN MATCH', onTap: ..., arrow: true)    // variant: primary (default) / ghost / dark
VoltButton('SCAN QR', onTap: ..., variant: VoltButtonVariant.dark, height: 46)
VoltIconButton(Icons.notifications_none, onTap: ..., badge: '2')  // circular hairline button
VoltChip('ALL DATES', selected: true, onTap: ...)    // 36px pill filter chip
VoltTag('CHECKED IN', tone: VoltTagTone.volt)        // neutral|volt|blue|orange|live|red
VoltCard(child: ..., watermark: '5V5')               // 28px gradient card, optional giant italic watermark
VoltPanel(child: ...)                                // flat 18px inner panel
VoltAvatar('A', color: Volt.volt) / VoltAvatar('+', ghost: true)
VoltProgress(0.14)                                   // 6px volt gradient bar
VoltSectionHeader('SQUAD LIST', trailing: '2 / 14 IN')
VoltField(controller: c, hint: 'EMAIL', icon: Icons.mail_outline, obscure: true)
VoltDock(items: [VoltDockItem(Icons.bolt,'Feed',onTap:...), ...], currentIndex: 0, onFabTap: ...)
VoltOpenSlot(label: 'Open slot')
VoltLogoMark(size: 42)
VoltGap(h: 12) / VoltGap(w: 8)
```

Text helpers: `Volt.display(size:, color:, height:)`, `Volt.body(size:, color:, weight:, letterSpacing:)`,
`Volt.eyebrow(color:)`, `Volt.number(size:, color:)`.

## Per-screen design intent (from the concept board)

### Entry
- **login_screen / register_screen** — `VoltBackground`; top `VoltLogoMark(size: 42)` + wordmark
  (`VoltTitle('JOMBOLA', size: 25)`); big headline `VoltTitle('FIND YOUR GAME.\nOWN THE PITCH.', size: 56)` (accent line may be volt via two Text widgets or a Row — mixing colours inside one headline: build two `VoltTitle`s, second `color: Volt.volt`); sub-line `Volt.body(size: 12.5, color: Volt.muted)`; two `VoltField`s (email, password); primary `VoltButton('LOG IN', arrow: true, height: 58)`; `VoltButton('CREATE ACCOUNT', variant: VoltButtonVariant.ghost)`; small footer "SECURED BY SUPABASE · PAYMENTS BY TOYYIBPAY" in eyebrow muted. Keep existing toggle behaviour (login/register mode swap).
- **splash_screen** — centered `VoltLogoMark(size: 64)` on `VoltBackground` + `VoltTitle('JOMBOLA', size: 40)` + small volt loading indicator. Keep routing logic unchanged.

### Player
- **player_home_screen (The Feed)** — header row: left `VoltEyebrow('PLAYER · ${user.displayName ?? ...}')`, `VoltTitle('THE FEED', size: 38)`; right `VoltIconButton(Icons.notifications_none, badge: unread)` + `VoltAvatar(...)`; location pill (`VoltPanel` radius pill): heat dot + `KUALA LUMPUR · {label}` + trailing `CHANGE`; horizontal filter `VoltChip`s (selected = volt); featured match card `VoltCard(watermark: matchFormat)` containing: row1 date block (`VoltNumber(day)` + month volt + `SUN · 8:00 PM`), right price `VoltNumber('RM${price}', color: Volt.volt)` + `/TICKET`; arena name `VoltTitle(size: 27)`; meta muted uppercase; `VoltProgress(joined/total)`; avatar stack (`VoltAvatar` + ghost `+`) and `X JOINED · Y SLOTS LEFT` caption; `VoltButton('JOIN MATCH', arrow: true, height: 46)` + round `VoltIconButton(Icons.location_on_outlined)` map button. Other matches as compact rows (`VoltPanel` with date block, arena, price volt, slots left). Bottom `VoltDock` (Feed/Bookings/FAB/Stats/Me) — wire FAB to same actions as before if any; otherwise just tabs existing. Keep distance/date filtering logic intact.
- **game_details_screen** — hero block (gradient panel with big `VoltTitle(matchFormat)` watermark e.g. via Stack + `Volt.display(size: 150, color: const Color(0x14D9FF3F))`), back circle `VoltIconButton(Icons.arrow_back)`, `VoltTag('Taken', tone: volt)` etc; arena name xl; meta line; facility `VoltTag`s; price row `VoltNumber('RM${price}', size: 58)` + right `VoltNumber('${totalSlots}', size: 30)` over `TOTAL SLOTS`; `VoltSectionHeader('SQUAD LIST', trailing: '${joined}/${total} IN')`; two squad `VoltPanel`s (blue/orange tinted titles `VoltTitle(size: 18, color: Volt.squadBlueTint / squadOrangeTint)`), player rows with `VoltAvatar` + name/position + `VoltTag` (`CHECKED IN` volt / `JOINED` neutral), open slot row (`VoltAvatar(ghost)` + `VoltOpenSlot`); sticky bottom `VoltButton('JOIN AS ${position}', arrow: true, height: 60)` + fee note line "RM17 TICKET + RM1 FPX + RM1.50 FEE = RM19.50" (build it dynamically from real price if the screen already computes fees; keep the checkout flow exactly as is).
- **payment_checkout_screen** — header `VoltEyebrow('STEP 2 OF 3')` + `VoltTitle('LOCK IN')` + 3-segment progress (three 3px bars, first two `Volt.volt`); mini match row (VoltPanel: date block, arena, price); Squad picker chips + Position picker `VoltChip`s (preserve selection logic); receipt `VoltCard`: rows ticket/FPX fee/fee with `Volt.body`, dashed divider (`DottedLine` via `CustomPaint` or `LayoutBuilder` dashed row — a simple `Row` of small dots ok), total row `VoltEyebrow('TOTAL', color: muted)` + `VoltNumber('RM 19.50', size: 50, color: Volt.volt)` using the real computed total variable; primary `VoltButton('PROCEED TO TOYYIBPAY', arrow: true, height: 60)` + secure line "ENCRYPTED · FPX · DUITNOW QR". Keep `PaymentRepository.createBill` / `MatchRepository.joinMatch` flow untouched.
- **my_bookings_screen / notifications_screen / stats_screen / review_players_screen / post_match_rating_screen / upgrade_to_owner_screen / profile_screen** — apply the same language: dark `VoltBackground`, `VoltTitle` headers, `VoltCard`/`VoltPanel` containers, `VoltTag`s for status, `VoltChip`s for star/rating selectors (stars: volt colour), `VoltButton` primaries, `VoltField`s for forms. Keep every repository call and navigation unchanged.

### Owner
- **owner_dashboard** — eyebrow `OWNER · {businessName}`, `VoltTitle(arena name, size: 38)`, `VoltTag('APPROVED', tone: volt)` when approved; two stat tiles (`VoltPanel`): V-for-volt revenue tile (volt fill panel with dark ink text) & matches count; "Tonight" card with joined/total + `VoltProgress`; 2×2 action grid (`VoltCard`s with icon in rounded square + italic stacked titles): Create game (volt fill), Manage games, Stats, Staff portal; recent ended match row with `VoltTag('UNPAID', tone: orange)` / `PAID` volt; `VoltDock`. Preserve navigation to existing screens.
- **manage_games_screen** — list of `VoltCard` match cards (date/time `VoltTitle`, format chip, joined/total `VoltProgress`, payout `VoltTag`, actions Edit price / Delete / Open staff portal as `VoltButton`s variant dark/ghost slim). Keep dialogs (restyle AlertDialogs dark via theme; set `backgroundColor: Volt.surface`).
- **create_game_screen / add_field_screen** — form screens: `VoltTitle` header, `VoltField`s, `VoltChip`/selectable `VoltPanel` rows for format/facilities, date/time pickers as `VoltPanel` tap rows, primary `VoltButton` submit. Map picker stays functional (style its app bar/CTA only).
- **owner_stats_screen** — stat tiles + list rows in Volt style.
- **owner_apply_screen** — form in Volt style.
- **owner/map_picker_screen** — only restyle header/CTA/containers; keep the map widget as is.

### Staff
- **staff_dashboard** — eyebrow `STAFF · MATCH DAY`, `VoltTitle('GROUND CONTROL', size: 38)`, `VoltTag('LIVE', tone: live)`; match list as `VoltCard`s with date block, arena, joined/total, `VoltTag` (LIVE/ENDED).
- **match_tracker_screen** — header `GROUND CONTROL` + match meta; scoreboard `VoltCard(watermark: 'VS')` with two sides (Squad Blue `VoltNumber` in volt, Squad Orange tint) and values bound to the same state variables; Check-in `VoltSectionHeader('CHECK-IN', trailing: 'x / y IN')` + `VoltPanel` list rows with `VoltAvatar`, name/position, trailing circular toggle (volt filled check when checked-in, hairline circle when not — GestureDetector calling existing toggle); actions row: `VoltButton('SCAN QR', variant: dark, height: 46)` + `VoltButton('TRACKER', variant: ghost, height: 46)`; live tracker tab: same stat chips/score buttons restyled (volt active, `VoltPanel` rows); bottom `VoltButton('FINALIZE MATCH', arrow: true, height: 58)`. Keep all setState/stat logic and repository calls identical. The QR scanner camera sub-screen: keep the scanner widget; just restyle its app bar/close/result banners using Volt colours.
- **boarding_pass_screen** — ticket-style `VoltCard` with QR (`QrImageView` stays), volt boarding pass header, player/team/position rows.

### Admin
- **hq_dashboard_screen** — `VoltEyebrow('HQ · ADMIN')` + `VoltTitle('COMMAND CENTRE', size: 38)`; 3-KPI band (`VoltPanel` with 3 equal cells split by hairlines: USERS / PLAYERS / PENDING in volt); Field approvals section: `VoltCard` per pending field (name `VoltTitle(size: 21)`, owner meta, `VoltTag('PENDING', tone: orange)`, `VoltButton('APPROVE', height: 44)` + `VoltButton('REJECT', variant: ghost, height: 44)`); Broadcast card: title + message `VoltField`s + `VoltButton('SEND TO ALL', arrow: true, height: 46)`; users list rows with `VoltAvatar`, role `VoltTag`, ban toggle (switch styled with `activeColor: Volt.volt`); tab bar for Dashboard/Payouts/Tribunal (if tabs exist) styled pill (`VoltChip`s) with volt active; footer counts `PAYOUTS · n PENDING` etc. Keep approval/broadcast/ban flows exactly.
- **admin_web_dashboard** — same Volt language for the web layout: header, broadcast composer, lists using `VoltCard` / `VoltPanel`, `VoltButton`s, dark canvas. Keep `kIsWeb` behaviour.
- **admin_player_review_screen (Tribunal)** — `VoltTitle('TRIBUNAL')` header, report cards with rating `VoltNumber` (colour red/orange for ≤2), reported user, reason; actions `VoltButton('WARN', variant: dark)`, `VoltButton('SUSPEND', variant: ghost?)`, map to existing action values (keep exact strings 'WARN'/'SUSPEND'/'DISMISS' used by `ReviewRepository.resolveReport`).
- **admin_payout_screen** — payout rows in `VoltCard` with `VoltNumber('RM xx.xx')` volt and `VoltButton('MARK PAID', height: 44)`.

## Verification

```
cd <your worktree>
~/development/flutter/bin/flutter pub get        # if .dart_tool missing
~/development/flutter/bin/dart analyze <your files>   # 0 errors, 0 warnings in YOUR files
```
Report per file: what changed (sections restyled), any behaviour you had to adjust, and the analyzer result.
