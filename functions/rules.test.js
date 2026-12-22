const { test, before, after, beforeEach } = require('node:test');
const fs = require('node:fs');
const path = require('node:path');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, updateDoc, serverTimestamp, writeBatch, deleteDoc, Timestamp, collection, getDocs } = require('firebase/firestore');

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


test('favorites can only be accessed by their owner', async () => {
  const own = doc(db('alice'), 'users/alice/favorites/node_123');
  const favorite = {name: 'Museum', latitude: 31.2, longitude: 29.9, category: 'museum'};
  await assertSucceeds(setDoc(own, favorite));
  await assertSucceeds(getDoc(own));
  await assertFails(getDoc(doc(db('bob'), 'users/alice/favorites/node_123')));
  await assertFails(setDoc(doc(db('bob'), 'users/alice/favorites/node_123'), favorite));
  await assertFails(setDoc(doc(db('alice'), 'users/alice/trips/test'), {title: 'test'}));
});

test('shared trip catalog: signed-in readers, owner-only writes, private expenses', async () => {
  const alice = db('alice');
  const bob = db('bob');
  const own = doc(alice, 'users/alice/trips/new');
  const shared = doc(alice, 'trips/new');
  const trip = {name:'Cairo Adventure', destination:'Giza', country:'Egypt',
    type:'Safari', budget:1500, notes:'Pyramids',
    startDate:Timestamp.fromDate(new Date('2027-01-01')),
    endDate:Timestamp.fromDate(new Date('2027-01-03')), createdAt:serverTimestamp()};
  const batch = writeBatch(alice);
  batch.set(own, trip);
  batch.set(shared, {...trip, ownerId:'alice'});
  await assertSucceeds(batch.commit());
  await assertSucceeds(getDoc(doc(bob,'trips/new')));
  await assertSucceeds(getDocs(collection(bob,'trips')));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(),'trips/new')));
  await assertFails(updateDoc(doc(bob,'trips/new'), {budget:1}));
  await assertFails(deleteDoc(doc(bob,'trips/new')));
  await assertFails(getDoc(doc(bob,'users/alice/trips/new')));
  await assertFails(getDoc(doc(bob,'users/alice/trips/new/expenses/private')));
  await assertFails(updateDoc(shared, {budget:1}));
  const edit = writeBatch(alice);
  edit.update(own, {budget:2000});
  edit.update(shared, {budget:2000});
  await assertSucceeds(edit.commit());
  const deletion = writeBatch(alice);
  deletion.delete(own);
  deletion.delete(shared);
  await assertSucceeds(deletion.commit());
});


test('seat bookings: atomic reservation, no duplicate or overbooking, owner cannot fake count, cancellation restores seats', async () => {
  const alice = db('alice');
  const bob = db('bob');
  const carol = db('carol');
  const own = doc(alice, 'users/alice/trips/seats');
  const listing = doc(alice, 'trips/seats');
  const trip = {name:'Beach', destination:'Alexandria', country:'Egypt', type:'Beach',
    budget:500, capacity:3, notes:null, startDate:Timestamp.fromDate(new Date('2099-01-01')),
    endDate:Timestamp.fromDate(new Date('2099-01-02')), createdAt:serverTimestamp()};
  const create = writeBatch(alice);
  create.set(own, trip);
  create.set(listing, {...trip, ownerId:'alice', bookedCount:0});
  await assertSucceeds(create.commit());

  function book(userDb, uid, people, newCount) {
    const batch = writeBatch(userDb);
    batch.set(doc(userDb, 'tripBookings/seats_'+uid), {
      tripId:'seats', uid, ownerId:'alice', people, pricePerPerson:500, createdAt:serverTimestamp()
    });
    batch.update(doc(userDb,'trips/seats'), {bookedCount:newCount});
    return batch.commit();
  }
  await assertSucceeds(book(bob,'bob',2,2));
  await assertFails(book(bob,'bob',1,3));
  await assertFails(book(carol,'carol',2,4));
  await assertFails(updateDoc(doc(carol,'trips/seats'), {bookedCount:3}));
  await assertFails(updateDoc(listing, {bookedCount:0}));
  await assertFails(deleteDoc(listing));
  await assertSucceeds(book(carol,'carol',1,3));
  await assertFails(getDoc(doc(carol,'tripBookings/seats_bob')));
  await assertSucceeds(getDoc(doc(alice,'tripBookings/seats_bob')));
  await assertFails(deleteDoc(doc(bob,'tripBookings/seats_bob')));
  const cancel = writeBatch(bob);
  cancel.delete(doc(bob,'tripBookings/seats_bob'));
  cancel.update(doc(bob,'trips/seats'),{bookedCount:1});
  await assertSucceeds(cancel.commit());
  await assertSucceeds(book(bob,'bob',2,3));
  const lower = writeBatch(alice);
  lower.update(own,{capacity:2});
  lower.update(listing,{capacity:2});
  await assertFails(lower.commit());
});

test('group participant avatar is shared only with trip members, and cannot be spoofed', async () => {
  await env.withSecurityRulesDisabled(async ctx => {
    const admin = ctx.firestore();
    await setDoc(doc(admin, 'trips/group1'), {ownerId: 'alice'});
    await setDoc(doc(admin, 'tripBookings/group1_bob'), {uid: 'bob', tripId: 'group1'});
    await setDoc(doc(admin, 'users/alice'), {name: 'Alice', photoData: 'AQID', photoUrl: null});
  });
  const path = 'trips/group1/participants/alice';
  const profile = {name: 'Alice', photoData: 'AQID', photoUrl: null};
  await assertSucceeds(setDoc(doc(db('alice'), path), profile));
  await assertSucceeds(getDoc(doc(db('bob'), path)));
  await assertFails(getDoc(doc(db('carol'), path)));
  await assertFails(setDoc(doc(db('bob'), path), profile));
  await assertFails(setDoc(doc(db('alice'), path), {...profile, name: 'Fake'}));
  await assertFails(getDoc(doc(db('bob'), 'users/alice')));
});

test('AI usage counters cannot be changed by a client', async () => {
  await assertFails(setDoc(doc(db('alice'), 'aiUsage/test'), {count: 0}));
});


test('group messages require membership and the real profile name', async () => {
  await env.withSecurityRulesDisabled(async ctx => {
    const admin = ctx.firestore();
    await setDoc(doc(admin, 'trips/group2'), {ownerId: 'alice'});
    await setDoc(doc(admin, 'tripBookings/group2_bob'), {uid: 'bob', tripId: 'group2'});
    await setDoc(doc(admin, 'users/bob'), {name: 'Bob', photoUrl: null});
  });
  const path = 'trips/group2/messages/message1';
  const message = {uid: 'bob', name: 'Bob', text: 'Hello', createdAt: serverTimestamp()};
  await assertSucceeds(setDoc(doc(db('bob'), path), message));
  await assertSucceeds(getDoc(doc(db('alice'), path)));
  await assertFails(getDoc(doc(db('carol'), path)));
  await assertFails(setDoc(doc(db('bob'), 'trips/group2/messages/spoof'), {...message, name: 'Alice'}));
});
