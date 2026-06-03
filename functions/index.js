const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

// ============================================================================
// 🤖 AUTOMATION 1: The "1 Slot Left" Alert (Fires Instantly on Update)
// ============================================================================
exports.lastSlotAlert = functions.firestore
    .document('matches/{matchId}')
    .onUpdate(async (change, context) => {
        const matchBefore = change.before.data();
        const matchAfter = change.after.data();

        const joinedBefore = matchBefore.joinedPlayers ? matchBefore.joinedPlayers.length : 0;
        const joinedAfter = matchAfter.joinedPlayers ? matchAfter.joinedPlayers.length : 0;
        const totalSlots = matchAfter.totalSlots || 10;

        // Trigger ONLY if someone just joined AND there is exactly 1 slot left
        if (joinedAfter > joinedBefore && (totalSlots - joinedAfter) === 1) {
            
            // Get all users who have FCM tokens saved
            const usersSnapshot = await admin.firestore().collection('users')
                .where('fcmToken', '!=', null).get();

            const tokens = [];
            usersSnapshot.forEach(doc => {
                const userData = doc.data();
                // Don't send it to people already in the match!
                const isAlreadyJoined = matchAfter.joinedPlayers.some(p => p.email === userData.email);
                if (!isAlreadyJoined && userData.fcmToken) {
                    tokens.push(userData.fcmToken);
                }
            });

            if (tokens.length > 0) {
                const payload = {
                    notification: {
                        title: `🚨 ONLY 1 SLOT LEFT!`,
                        body: `${matchAfter.fieldName} needs one last player. Secure your spot now!`,
                    }
                };
                return admin.messaging().sendToDevice(tokens, payload);
            }
        }
        return null;
    });

// ============================================================================
// ⏱️ AUTOMATION 2: The 3-Hour Pre-Match Reminder (Runs every 15 mins)
// ============================================================================
exports.threeHourReminder = functions.pubsub.schedule('every 15 minutes').onRun(async (context) => {
    const now = Date.now();
    const threeHoursFromNow = now + (3 * 60 * 60 * 1000);
    const threeHoursAnd15Mins = threeHoursFromNow + (15 * 60 * 1000);

    // Find matches starting in exactly 3 hours that haven't had a reminder sent yet
    const snapshot = await admin.firestore().collection('matches')
        .where('kickoff_timestamp', '>=', threeHoursFromNow)
        .where('kickoff_timestamp', '<', threeHoursAnd15Mins)
        .where('flags.sent_3hr_reminder', '==', false)
        .get();

    if (snapshot.empty) return null;

    for (const doc of snapshot.docs) {
        const match = doc.data();
        const joinedPlayers = match.joinedPlayers || [];
        const tokens = [];

        // Find the device tokens for the players who joined
        for (const player of joinedPlayers) {
            const email = player.email;
            const userSnapshot = await admin.firestore().collection('users').where('email', '==', email).get();
            if (!userSnapshot.empty) {
                const userData = userSnapshot.docs[0].data();
                if (userData.fcmToken) tokens.push(userData.fcmToken);
            }
        }

        if (tokens.length > 0) {
            const payload = {
                notification: {
                    title: "⚽ KICKOFF IN 3 HOURS!",
                    body: `Lace up your boots! Your match at ${match.fieldName} starts soon.`,
                }
            };
            await admin.messaging().sendToDevice(tokens, payload);
        }

        // Mark the reminder as sent so we don't spam them 15 mins later
        await doc.ref.update({ 'flags.sent_3hr_reminder': true });
    }
    return null;
});

// ============================================================================
// 📢 AUTOMATION 3: Global Admin Broadcasts (Fires when a broadcast is posted)
// ============================================================================
exports.sendGlobalBroadcast = functions.firestore
    .document('broadcasts/{broadcastId}')
    .onCreate(async (snap, context) => {
        const broadcastData = snap.data();
        const title = broadcastData.title || "📢 JOMBOLA UPDATE";
        const message = broadcastData.message || "New announcement from HQ!";

        // 1. Get ALL users who have an FCM Token
        const usersSnapshot = await admin.firestore().collection('users')
            .where('fcmToken', '!=', null).get();

        if (usersSnapshot.empty) {
            console.log("No users with tokens found.");
            return null;
        }

        // 2. Extract the tokens into a massive array
        const tokens = [];
        usersSnapshot.forEach(doc => {
            const token = doc.data().fcmToken;
            if (token) tokens.push(token);
        });

        // 3. Prepare the Push Notification Payload
        const payload = {
            notification: {
                title: title,
                body: message,
                // Optional: You can add an image URL here if you want image notifications later!
            }
        };

        // 4. Fire the blast to all devices!
        console.log(`Blasting broadcast to ${tokens.length} devices...`);
        return admin.messaging().sendToDevice(tokens, payload);
    });