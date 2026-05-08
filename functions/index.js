const admin = require("firebase-admin");
const functions = require("firebase-functions");

admin.initializeApp();

exports.onTransactionCreated = functions.firestore
  .document("users/{userId}/transactions/{transactionId}")
  .onCreate(async (snapshot, context) => {
    const transaction = snapshot.data();
    if (!transaction || transaction.type !== "expense") {
      return null;
    }

    const userId = context.params.userId;
    const category = transaction.category || "Other";

    const budgetRef = admin
      .firestore()
      .doc(`users/${userId}/budgetLimits/${category}`);
    const budgetSnap = await budgetRef.get();
    const budgetLimit = Number(budgetSnap.data()?.limit || 0);
    if (budgetLimit <= 0) {
      return null;
    }

    const expensesSnap = await admin
      .firestore()
      .collection(`users/${userId}/transactions`)
      .where("type", "==", "expense")
      .where("category", "==", category)
      .get();

    const totalSpent = expensesSnap.docs.reduce((sum, doc) => {
      return sum + Number(doc.data().amount || 0);
    }, 0);
    const ratio = totalSpent / budgetLimit;
    if (ratio < 0.8) {
      return null;
    }

    const percentage = Math.round(ratio * 100);
    const remaining = Math.max(0, budgetLimit - totalSpent);
    const exceeded = ratio >= 1;
    const title = exceeded ? "Budget exceeded" : "Budget almost full";
    const body = exceeded
      ? `${category} budget exceeded. Spent UGX ${Math.round(totalSpent)} / UGX ${Math.round(budgetLimit)}.`
      : `${category} budget is ${percentage}% used. Remaining UGX ${Math.round(remaining)}.`;

    await admin
      .firestore()
      .collection(`users/${userId}/notifications`)
      .add({
        title,
        body,
        category,
        ratio,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    const userRef = admin.firestore().doc(`users/${userId}`);
    const userSnap = await userRef.get();
    const tokens = userSnap.data()?.fcmTokens || [];
    if (!Array.isArray(tokens) || tokens.length === 0) {
      return null;
    }

    const response = await admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title,
        body,
      },
      data: {
        type: "budget_alert",
        category,
        ratio: ratio.toFixed(2),
      },
      android: {
        priority: "high",
        notification: {
          channelId: "budget_alerts",
        },
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
          },
        },
      },
    });

    if (response.failureCount > 0) {
      const invalidTokens = [];
      response.responses.forEach((r, i) => {
        if (!r.success) {
          invalidTokens.push(tokens[i]);
        }
      });
      if (invalidTokens.length > 0) {
        await userRef.set(
          {
            fcmTokens: admin.firestore.FieldValue.arrayRemove(...invalidTokens),
          },
          {merge: true},
        );
      }
    }

    return null;
  });
