# JomBola — Firebase → Supabase migration guide

Branch: `refactor/supabase`. Target: mobile-first (Android + iOS), Flutter web
kept working where cheap. Supabase replaces Firebase Auth, Firestore and the
FCM Cloud Functions.

## Architecture

```
lib/data/                 <- NEW data access layer (only place that talks to Supabase)
  supabase_client.dart    <- `supabase` client, fromRow/toRow camelCase<->snake_case helpers
  profile_repository.dart <- old `users` collection
  field_repository.dart   <- old `fields` collection
  match_repository.dart   <- old `matches` collection + RPCs (join/checkin/finalize/rate)
  notification_repository.dart <- old users/{uid}/notifications subcollection
  review_repository.dart  <- old `reviews`, `player_reviews`, `player_reports`
  broadcast_repository.dart <- old `broadcasts`
  payment_repository.dart <- calls the `create-bill` Edge Function (ToyyibPay)
lib/services/authentication_service.dart <- AuthService (Supabase Auth), static methods
lib/utils/notification_service.dart      <- facade over NotificationRepository (unchanged API)
supabase/schema.sql                       <- tables + RLS + RPCs (run once in SQL Editor)
supabase/functions/create-bill            <- ToyyibPay bill creation (secret key stays server-side)
supabase/functions/toyyibpay-callback     <- ToyyibPay callback -> payments table
```

**Screens must not import `supabase_flutter` or `cloud_firestore` directly.**
They call repositories only. Every repository returns the same camelCase map
shape the old Firestore documents had, **plus an `id` key**, so `data['fieldName']`
reads keep working.

## The golden rules

1. `FirebaseFirestore.instance.collection('matches').docs` → repository
   call returning `List<Map<String, dynamic>>`; a document is a
   `Map<String, dynamic>`, not a `DocumentSnapshot`.
   - `doc.data() as Map<String, dynamic>` → `doc` (it already IS the map)
   - `doc.id` → `doc['id']`
   - `snapshot.data!.docs` → `snapshot.data!` (use `snapshot.data ?? []` if the
     old code tolerated no data)
2. `StreamBuilder<QuerySnapshot>` → `StreamBuilder<List<Map<String, dynamic>>>`.
   `StreamBuilder<DocumentSnapshot>` → `StreamBuilder<Map<String, dynamic>>`
   (the stream is nullable: `snapshot.data` can be null; `snapshot.hasData`
   still works).
3. Remove every `FieldValue.serverTimestamp()` / `Timestamp.now()`: the
   database fills `created_at` itself. Never insert `createdAt`.
   (`toRow` also aliases a `'timestamp'` key to `created_at`.)
4. `FieldValue.arrayUnion` / `arrayRemove` / `increment` / `WriteBatch` are
   replaced by the RPC helpers listed below. Do not re-implement them client
   side.
5. Auth calls go to `AuthService` (static methods):
   - `AuthService.login(email, password)` → `JomBolaUser?`
   - `AuthService.registerPlayer(email: ..., password: ...)` → `JomBolaUser?`
   - `AuthService.getCurrentUser()` → `JomBolaUser?`
   - `AuthService.signOut()`
   - `AuthService.updateProfile(uid, {...})` (was `users.doc(uid).update`)
   `FirebaseAuthException` → catch generic `Object e` and display
   `errorMessage(e)` (from `lib/data/supabase_client.dart`).
6. Do NOT edit `lib/data/**`, `lib/services/authentication_service.dart`,
   `lib/utils/notification_service.dart`, `lib/main.dart`, `pubspec.yaml`.

## Collection → repository cheat sheet

| Old Firestore call | New call |
|---|---|
| `collection('matches').orderBy('createdAt', descending: true).snapshots()` | `MatchRepository.watchAll()` |
| `collection('matches').orderBy('createdAt', descending: false).snapshots()` | `MatchRepository.watchAll(newestFirst: false)` |
| `collection('matches').doc(id).snapshots()` | `MatchRepository.watchMatch(id)` |
| `collection('matches').doc(id).get()` | `MatchRepository.getMatch(id)` |
| `collection('matches').where('isEnded', isEqualTo: true).get()` | `MatchRepository.getEndedMatches()` |
| `collection('matches').where('isEnded', ...).where('payout_status', ...).snapshots()` | `MatchRepository.watchUnpaidEnded()` |
| `collection('matches').where('ownerId', isEqualTo: uid).snapshots()` | `MatchRepository.watchByOwner(uid)` |
| `collection('matches').where('fieldId', ...).orderBy('createdAt', desc).snapshots()` | `MatchRepository.watchByField(fieldId)` |
| `collection('matches').add({...})` | `await MatchRepository.createMatch({...})` → returns id |
| `collection('matches').doc(id).update({...})` | `await MatchRepository.updateMatch(id, {...})` |
| `collection('matches').doc(id).delete()` | `await MatchRepository.deleteMatch(id)` |
| `collection('matches').doc(id).update({'payout_status': 'paid', 'payout_date': ...})` | `await MatchRepository.markPayoutPaid(id)` |
| `collection('fields').where('ownerId', isEqualTo: uid).snapshots()` | `FieldRepository.watchFieldsByOwner(uid)` |
| `collection('fields').where('isApproved', isEqualTo: false).snapshots()` | `FieldRepository.watchPendingFields()` |
| `collection('fields').doc(id).get()` | `FieldRepository.getField(id)` |
| `collection('fields').add({...})` | `await FieldRepository.addField({...})` |
| `collection('fields').doc(id).update({...})` | `await FieldRepository.updateField(id, {...})` |
| `collection('fields').doc(id).delete()` | `await FieldRepository.deleteField(id)` |
| `collection('users').snapshots()` | `ProfileRepository.watchAllUsers()` (optional `role: 'player'/'field_owner'`) |
| `collection('users').where('email', isEqualTo: x).get()` | `ProfileRepository.findByEmail(x)` → `JomBolaUser?` |
| `collection('users').doc(uid).get()` | `ProfileRepository.getUser(uid)` → `JomBolaUser?` |
| `collection('users').doc(uid).update({...})` | `ProfileRepository.updateUser(uid, {...})` |
| `users.doc(uid).collection('notifications').orderBy('createdAt', desc).snapshots()` | `NotificationRepository.watchNotifications(uid)` |
| `users.doc(uid).collection('notifications').where('isRead', ==, false).snapshots()` | `NotificationRepository.watchUnread(uid)` |
| `users.doc(uid).collection('notifications').add({...})` | `NotificationRepository.sendInAppNotification(targetUserId: uid, type: ..., title: ..., message: ...)` |
| `...notifications.doc(id).update({'isRead': true})` | `NotificationRepository.markRead(id)` |
| `collection('reviews').where('targetEmail', isEqualTo: email).get()` | `ReviewRepository.getMemberReviews(email)` → `List<Map>` with `'stars'` |
| `collection('player_reviews').add({...})` | `ReviewRepository.addPlayerReview({...})` |
| `collection('player_reports').add({...})` | `ReviewRepository.addPlayerReport({...})` |
| `collection('player_reports').where('status','pending')...snapshots()` | `ReviewRepository.watchPendingReports()` |
| `collection('broadcasts').add({...})` | `BroadcastRepository.sendBroadcast(title: ..., message: ..., sentBy: ...)` |

## Special flows (do not hand-roll these)

### Join a match after payment (`payment_checkout_screen.dart`)
Replace the raw `http.post` to ToyyibPay + the `FieldValue.arrayUnion/increment`
update with:

```dart
final billCode = await PaymentRepository.createBill(
  matchId: widget.matchId,
  team: widget.selectedTeam,
  position: widget.selectedPosition,
  price: widget.price,
  playerName: widget.user.displayName ?? widget.user.email.split('@')[0],
  playerEmail: widget.user.email,
);
// ...push PaymentWebviewScreen(billCode: billCode) as before...
// on paymentSuccess == true:
await MatchRepository.joinMatch(
  matchId: widget.matchId,
  email: widget.user.email,
  name: widget.user.displayName ?? widget.user.email.split('@')[0],
  position: widget.selectedPosition,
  team: widget.selectedTeam,
  price: widget.price,
);
// NotificationService.sendInAppNotification(...) stays unchanged
```
The fee math (RM1.50 owner fee, RM3.00 JomBola profit, RM1.00 FPX) lives in
the repository / Edge Function now — delete it from the screen.
Remove the now-unused `http`, `dart:convert`, `flutter_dotenv` imports.

### Post-match ratings (`post_match_rating_screen.dart`)
Replace the whole `WriteBatch` block with:

```dart
await MatchRepository.submitRatings(
  matchId: widget.matchId,
  reviewerEmail: widget.currentUser.email,
  ratings: _ratings,
  comments: {
    for (final entry in _comments.entries)
      if (entry.value.text.trim().isNotEmpty) entry.key: entry.value.text.trim(),
  },
);
```
(The RPC inserts the reviews, queues `player_reports` for stars <= 2 and
appends the reviewer to `ratedByEmails`.)

### Match tracker (`match_tracker_screen.dart`)
- check-in toggle → `MatchRepository.setCheckIn(matchId: widget.matchId, email: email, checkedIn: <desired bool>)`
- finalize → `MatchRepository.finalizeMatch(matchId: widget.matchId, matchStats: _liveStats, blueScore: finalBlueScore, orangeScore: finalOrangeScore, winner: winner)`

### Moderation (`admin_player_review_screen.dart`)
Resolve + penalty in one call:
`ReviewRepository.resolveReport(reportId: reportId, action: actionType, targetUserId: targetUserId)`

## Verification
After editing only your files:

```
cd /home/feeq/share/projects/FYP
~/development/flutter/bin/dart analyze lib/screens/<your files...>
```
Your files must have **zero** analyzer errors (warnings about unused imports
or deprecated APIs should be cleaned up too). Never run `flutter pub get`
or edit generated files.
