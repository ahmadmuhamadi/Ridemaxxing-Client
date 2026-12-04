import * as admin from 'firebase-admin';
import { onDocumentCreated, onDocumentUpdated } from 'firebase-functions/v2/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';

admin.initializeApp();

const db = admin.firestore();
const messaging = admin.messaging();

interface NotificationPreferences {
  rideUpdates?: boolean;
  messages?: boolean;
  deals?: boolean;
}

/**
 * Sends a multicast FCM notification to a user's registered tokens and
 * removes any stale/unregistered tokens from `users/{uid}.fcmTokens`.
 */
async function sendToUserTokens(
  uid: string,
  preferenceKey: keyof NotificationPreferences,
  title: string,
  body: string,
  data: Record<string, string>,
): Promise<void> {
  const userSnap = await db.collection('users').doc(uid).get();
  if (!userSnap.exists) return;

  const userData = userSnap.data() ?? {};
  const prefs = (userData.notificationPreferences ?? {}) as NotificationPreferences;
  if (prefs[preferenceKey] === false) return;

  const tokens = (userData.fcmTokens as string[] | undefined) ?? [];
  if (tokens.length === 0) return;

  const response = await messaging.sendEachForMulticast({
    tokens,
    notification: { title, body },
    data: { ...data, title, body },
  });

  const staleTokens: string[] = [];
  response.responses.forEach((res, idx) => {
    const code = res.error?.code;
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
      .doc(uid)
      .update({
        fcmTokens: admin.firestore.FieldValue.arrayRemove(...staleTokens),
      });
  }
}

/**
 * Notifies a rider when a ride document's `status` changes.
 */
export const notifyUserOnRideUpdate = onDocumentUpdated(
  'rides/{rideId}',
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;
    if (before.status === after.status) return;

    const riderId = after.riderId as string | undefined;
    if (!riderId) return;

    await sendToUserTokens(
      riderId,
      'rideUpdates',
      'Ride Update',
      `Your ride status is now: ${String(after.status)}`,
      {
        type: 'ride_update',
        rideId: event.params.rideId,
        status: String(after.status),
      },
    );
  },
);

/**
 * Notifies a recipient when a new chat message document is created.
 */
export const notifyUserOnMessage = onDocumentCreated(
  'chats/{chatId}/messages/{messageId}',
  async (event) => {
    const message = event.data?.data();
    if (!message) return;

    const recipientId = message.recipientId as string | undefined;
    if (!recipientId) return;

    const senderName = (message.senderName as string | undefined) ?? 'New message';
    const text = (message.text as string | undefined) ?? '';

    await sendToUserTokens(recipientId, 'messages', senderName, text, {
      type: 'message',
      chatId: event.params.chatId,
      messageId: event.params.messageId,
    });
  },
);

/**
 * Sends an FCM push whenever a document is created in `notifications/{notificationId}`.
 */
export const onNotificationCreated = onDocumentCreated(
  'notifications/{notificationId}',
  async (event) => {
    const doc = event.data?.data();
    if (!doc) return;

    const recipientId = doc.recipientId as string | undefined;
    const title = doc.title as string | undefined;
    const body = doc.body as string | undefined;
    if (!recipientId || !title || !body) return;

    const type = (doc.type as string | undefined) ?? 'message';
    const prefKey: keyof NotificationPreferences =
      type === 'ride_update'
        ? 'rideUpdates'
        : type === 'deal'
          ? 'deals'
          : 'messages';

    const rawData = (doc.data as Record<string, unknown> | undefined) ?? {};
    const stringData: Record<string, string> = {};
    for (const [k, v] of Object.entries(rawData)) {
      stringData[k] = String(v);
    }

    await sendToUserTokens(recipientId, prefKey, title, body, {
      ...stringData,
      type,
      notificationId: event.params.notificationId,
    });
  },
);

/**
 * Broadcasts a promotional deal notification to the `deals` FCM topic.
 */
export const sendDealNotification = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Authentication required.');
  }

  const title = request.data?.title as string | undefined;
  const body = request.data?.body as string | undefined;
  if (!title || !body) {
    throw new HttpsError('invalid-argument', 'Both title and body are required.');
  }

  const messageId = await messaging.send({
    topic: 'deals',
    notification: { title, body },
    data: { type: 'deal', title, body },
  });

  return { messageId };
});
