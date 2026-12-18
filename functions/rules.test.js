const { test, before, after, beforeEach } = require('node:test');
const fs = require('node:fs');
const path = require('node:path');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, updateDoc, serverTimestamp } = require('firebase/firestore');

let env;
const projectId = 'demo-tripmate';
before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: {
      host: '127.0.0.1', port: 8080,
      rules: fs.readFileSync(path.join(__dirname, '../firestore.rules'), 'utf8')
    }
  });
});
beforeEach(async () => env.clearFirestore());
after(async () => { if (env) await env.cleanup(); });

const data = uid => ({uid, name: 'Traveler', email: uid + '@example.com', photoUrl: null, createdAt: serverTimestamp()});
const db = uid => env.authenticatedContext(uid, {email: uid + '@example.com'}).firestore();

test('owner creates and reads own profile', async () => {
  const ref = doc(db('alice'), 'users/alice');
  await assertSucceeds(setDoc(ref, data('alice')));
  await assertSucceeds(getDoc(ref));
  await assertSucceeds(updateDoc(ref, {name: 'Alice'}));
  await assertSucceeds(updateDoc(ref, {name: 'O'}));
  await assertFails(updateDoc(ref, {name: ''}));
});

test('other users cannot read or change private profiles', async () => {
  await assertSucceeds(setDoc(doc(db('alice'), 'users/alice'), data('alice')));
  await assertFails(getDoc(doc(db('bob'), 'users/alice')));
  await assertFails(updateDoc(doc(db('bob'), 'users/alice'), {name: 'Bob'}));
});

test('unauthenticated requests denied', async () => {
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'users/alice')));
});

test('user cannot change uid or add privileged fields', async () => {
  const ref = doc(db('alice'), 'users/alice');
  await assertSucceeds(setDoc(ref, data('alice')));
  await assertFails(updateDoc(ref, {uid: 'bob'}));
  await assertFails(updateDoc(ref, {admin: true}));
});

test('device tokens are private and matched to document ID', async () => {
  const ref = doc(db('alice'), 'users/alice/devices/test-token');
  await assertSucceeds(setDoc(ref, {token: 'test-token', updatedAt: serverTimestamp()}));
  await assertFails(getDoc(doc(db('bob'), 'users/alice/devices/test-token')));
  await assertFails(setDoc(ref, {token: 'other-token', updatedAt: serverTimestamp()}));
});

test('other paths are denied until team adds rules', async () => {
  await assertFails(setDoc(doc(db('alice'), 'trips/example'), {ownerId: 'alice'}));
});

test('extended profile supports existing documents and private settings', async () => {
  const ref = doc(db('alice'), 'users/alice');
  await assertSucceeds(setDoc(ref, data('alice')));
  await assertSucceeds(updateDoc(ref, {phone: '+201234567890', country: 'Egypt', photoData: 'AQID', sharePhone: true, shareCountry: false}));
  await assertFails(getDoc(doc(db('bob'), 'users/alice')));
  await assertFails(updateDoc(ref, {sharePhone: 'yes'}));
  await assertFails(updateDoc(ref, {country: 'x'.repeat(81)}));
  await assertFails(updateDoc(ref, {photoData: 'x'.repeat(180001)}));
});
