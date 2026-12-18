const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');

const keyPath = path.join(__dirname, 'serviceAccountKey.json');

if (!fs.existsSync(keyPath) && !process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  console.error(
    'Missing scripts/serviceAccountKey.json.\n' +
      'Download it from Firebase Console -> Project Settings -> Service accounts -> Generate new private key,\n' +
      'then save it as scripts/serviceAccountKey.json.',
  );
  process.exit(1);
}

admin.initializeApp({
  credential: fs.existsSync(keyPath)
    ? admin.credential.cert(require(keyPath))
    : admin.credential.applicationDefault(),
});

const db = admin.firestore();
const messaging = admin.messaging();

function prefKeyForType(type) {
  if (type === 'ride_update') return 'rideUpdates';
  if (type === 'deal') return 'deals';
  return 'messages';
}

async function deliverNotification(docId, doc) {
  const { recipientId, title, body, type = 'message', data = {} } = doc;
  if (!recipientId || !title || !body) {
    console.log(`[skip] ${docId}: missing recipientId, title, or body`);
    return;
  }

  const userSnap = await db.collection('users').doc(recipientId).get();
  if (!userSnap.exists) {
    console.log(`[skip] ${docId}: user ${recipientId} not found`);
    return;
  }

  const userData = userSnap.data() || {};
  const prefs = userData.notificationPreferences || {};
  const prefKey = prefKeyForType(type);
  if (prefs[prefKey] === false) {
    console.log(`[skip] ${docId}: ${recipientId} opted out of ${prefKey}`);
    return;
  }

  const tokens = Array.isArray(userData.fcmTokens) ? userData.fcmTokens : [];
  if (tokens.length === 0) {
    console.log(`[skip] ${docId}: no fcmTokens for user ${recipientId}`);
    return;
  }

  const stringData = Object.fromEntries(
    Object.entries(data).map(([k, v]) => [k, String(v)]),
  );

  const response = await messaging.sendEachForMulticast({
    tokens,
    notification: { title, body },
    data: { ...stringData, type, notificationId: docId, title, body },
  });

  console.log(
    `[sent] ${docId} -> ${recipientId} (${response.successCount}/${tokens.length} succeeded)`,
  );

  const staleTokens = [];
  response.responses.forEach((res, idx) => {
    const code = res.error && res.error.code;
    if (
      !res.success &&
      (code === 'messaging/registration-token-not-registered' ||
        code === 'messaging/invalid-registration-token')
    ) {
      staleTokens.push(tokens[idx]);
    }
  });

  if (staleTokens.length > 0) {
    await db
      .collection('users')
      .doc(recipientId)
      .update({
        fcmTokens: admin.firestore.FieldValue.arrayRemove(...staleTokens),
      });
    console.log(`[cleanup] removed ${staleTokens.length} stale token(s)`);
  }
}

let initialSnapshot = true;
let unsubscribe = null;

function startWatcher() {
  console.log('Watching Firestore "notifications" collection for new docs...');
  unsubscribe = db.collection('notifications').onSnapshot(
    (snapshot) => {
      if (initialSnapshot) {
        initialSnapshot = false;
        console.log(`Ready (skipped ${snapshot.size} existing doc(s)).`);
        return;
      }

      for (const change of snapshot.docChanges()) {
        if (change.type === 'added') {
          deliverNotification(change.doc.id, change.doc.data()).catch((err) => {
            console.error(`[error] ${change.doc.id}:`, err);
          });
        }
      }
    },
    (err) => {
      console.error('Firestore listener error (reconnecting in 3s):', err.message || err);
      if (unsubscribe) unsubscribe();
      setTimeout(startWatcher, 3000);
    },
  );
}

startWatcher();
