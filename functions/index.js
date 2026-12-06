const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();

/**
 * Sends a real FCM push notification to the recipient device whenever a
 * chat message or swap notification document is created in Firestore.
 * Supports Foreground, Background, and Killed/Terminated states.
 */
exports.sendPushNotificationOnCreate = onDocumentCreated(
  {
    document: "notifications/{notificationId}",
    region: "asia-south1",
  },
  async (event) => {
    const data = event.data?.data();
    if (!data) return;

    const recipientUid = String(data.recipientUid || "").trim();
    if (!recipientUid) return;

    const deviceSnap = await admin
      .firestore()
      .collection("user_devices")
      .doc(recipientUid)
      .get();

    if (!deviceSnap.exists) return;
    const deviceData = deviceSnap.data() || {};
    const fcmToken = String(deviceData.fcmToken || "").trim();
    const enabled = deviceData.notificationsEnabled !== false;
    if (!fcmToken || !enabled) return;

    const title = String(data.title || "Swapistry").slice(0, 120);
    const body = String(data.body || "").slice(0, 500);
    const conversationId = String(data.conversationId || "");
    const senderUid = String(data.senderUid || "");
    const type = String(data.type || "chat_message");

    const message = {
      token: fcmToken,
      notification: {
        title,
        body,
      },
      data: {
        title,
        body,
        conversationId,
        senderUid,
        type,
      },
      android: {
        priority: "high",
        notification: {
          channelId: "swapistry_messages_channel",
          priority: "high",
          sound: "default",
        },
      },
      apns: {
        headers: {
          "apns-priority": "10",
        },
        payload: {
          aps: {
            alert: {
              title,
              body,
            },
            sound: "default",
            badge: 1,
            "content-available": 1,
          },
        },
      },
    };

    try {
      await admin.messaging().send(message);
    } catch (err) {
      const code = err?.code || "";
      if (
        code === "messaging/registration-token-not-registered" ||
        code === "messaging/invalid-registration-token"
      ) {
        await admin
          .firestore()
          .collection("user_devices")
          .doc(recipientUid)
          .delete();
      } else {
        console.error("Error sending FCM notification:", err);
      }
    }
  }
);
