const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { onDocumentCreated } = require('firebase-functions/v2/firestore');

initializeApp();
const region = 'europe-west1';

// Check only the signed-in user's profile.
exports.profileStatus = onCall({ region }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const profile = await getFirestore().collection('users').doc(request.auth.uid).get();
  return { ready: profile.exists };
});

// A new registered device receives a welcome notification once.
exports.welcomeDevice = onDocumentCreated({
  document: 'users/{uid}/devices/{token}', region
}, async (event) => {
  const token = event.data?.data()?.token;
  if (typeof token !== 'string' || token.length === 0) return;
  if (process.env.FUNCTIONS_EMULATOR === 'true') {
    console.log('Welcome notification simulated locally.');
    return;
  }
  try {
    await getMessaging().send({
      token,
      notification: {
        title: 'Welcome to TripMate',
        body: 'You are ready to plan your next adventure.'
      }
    });
  } catch (error) {
    if (error.code === 'messaging/registration-token-not-registered') {
      await event.data.ref.delete();
      return;
    }
    throw error;
  }
});
