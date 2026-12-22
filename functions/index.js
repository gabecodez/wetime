const {randomBytes} = require('node:crypto');
const {initializeApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {getFirestore, Timestamp} = require('firebase-admin/firestore');
const {onCall, HttpsError} = require('firebase-functions/v2/https');

initializeApp();
const db = getFirestore();
const activities = new Set(['anything', 'coffee', 'food', 'walk', 'games']);
const durations = new Set([30, 60, 120, 240]);
const reportReasons = new Set(['harassment', 'inappropriateName', 'childSafety', 'spam', 'other']);
const names = new Intl.Segmenter(undefined, {granularity: 'grapheme'});

const profile = (uid) => db.collection('profiles').doc(uid);
const invite = (code) => db.collection('invites').doc(code);
const status = (uid) => db.collection('availability').doc(uid);
const connection = (members) => db.collection('connections').doc(members.join('~'));

async function activeProfile(tx, uid) {
  const data = (await tx.get(profile(uid))).data();
  if (!data || data.deleting) {
    throw new HttpsError('failed-precondition', 'An active profile is required.');
  }
  return data;
}

async function saveProfile(uid, name, guidelinesAccepted) {
  const displayName = typeof name === 'string' && name.length <= 256 ? name.trim() : '';
  if (!displayName || [...names.segment(displayName)].length > 36) {
    throw new HttpsError('invalid-argument', 'Enter a name of 1–36 characters.');
  }
  const code = randomBytes(6).toString('hex').toUpperCase();
  await db.runTransaction(async (tx) => {
    if ((await tx.get(profile(uid))).exists) {
      throw new HttpsError('already-exists', 'Your profile already exists.');
    }
    tx.create(invite(code), {uid});
    tx.create(profile(uid), {name: displayName, code, guidelinesAccepted: guidelinesAccepted === true});
  });
}

async function acceptGuidelines(uid) {
  await db.runTransaction(async (tx) => {
    await activeProfile(tx, uid);
    tx.update(profile(uid), {guidelinesAccepted: true});
  });
}

async function rotateInvite(uid) {
  const code = randomBytes(6).toString('hex').toUpperCase();
  await db.runTransaction(async (tx) => {
    const current = await activeProfile(tx, uid);
    tx.create(invite(code), {uid});
    tx.delete(invite(current.code));
    tx.update(profile(uid), {code});
  });
}

async function requestFriend(uid, code) {
  if (typeof code !== 'string' || !/^[0-9A-F]{12}$/.test(code)) {
    throw new HttpsError('invalid-argument', 'Enter a 12-character invite code.');
  }
  await db.runTransaction(async (tx) => {
    const sender = await activeProfile(tx, uid);
    const target = (await tx.get(invite(code))).data();
    if (!target) throw new HttpsError('not-found', 'That invite code is unavailable.');
    if (target.uid === uid) {
      throw new HttpsError('invalid-argument', 'This is your own invite code.');
    }
    const recipient = await activeProfile(tx, target.uid);
    const members = [uid, target.uid].sort();
    const ref = connection(members);
    const existing = (await tx.get(ref)).data();
    if (existing?.state === 'blocked') {
      throw new HttpsError('not-found', 'That invite code is unavailable.');
    }
    if (existing) {
      throw new HttpsError('already-exists', existing.state === 'accepted'
        ? 'You are already friends.'
        : 'There is already a request between you.');
    }
    tx.create(ref, {
      members,
      names: members.map((member) => member === uid ? sender.name : recipient.name),
      sender: uid,
      state: 'pending',
    });
  });
}

async function changeConnection(uid, id, action) {
  if (typeof id !== 'string' || id.length > 260 || !/^[^~/]+~[^~/]+$/.test(id)) {
    throw new HttpsError('invalid-argument', 'Invalid friend request.');
  }
  await db.runTransaction(async (tx) => {
    await activeProfile(tx, uid);
    const ref = db.collection('connections').doc(id);
    const data = (await tx.get(ref)).data();
    if (!data?.members.includes(uid)) {
      throw new HttpsError('not-found', 'This connection is unavailable.');
    }
    if (action === 'accept') {
      if (data.state !== 'pending' || data.sender === uid) {
        throw new HttpsError('failed-precondition', 'Only the recipient can accept a pending request.');
      }
      const other = data.members.find((member) => member !== uid);
      await activeProfile(tx, other);
      tx.update(ref, {state: 'accepted'});
    } else if (action === 'block') {
      const blockedBy = [...new Set([...(data.blockedBy ?? []), uid])];
      tx.update(ref, {state: 'blocked', blockedBy});
    } else if (data.state === 'blocked') {
      if (!data.blockedBy.includes(uid)) {
        throw new HttpsError('permission-denied', 'This connection is unavailable.');
      }
      const blockedBy = data.blockedBy.filter((member) => member !== uid);
      if (blockedBy.length) tx.update(ref, {blockedBy});
      else tx.delete(ref);
    } else {
      tx.delete(ref);
    }
  });
}

async function reportConnection(uid, id, reason) {
  if (typeof id !== 'string' || id.length > 260 || !/^[^~/]+~[^~/]+$/.test(id) ||
      !reportReasons.has(reason)) {
    throw new HttpsError('invalid-argument', 'Choose a reason to submit your report.');
  }
  await db.runTransaction(async (tx) => {
    await activeProfile(tx, uid);
    const friendship = (await tx.get(db.collection('connections').doc(id))).data();
    if (!friendship?.members.includes(uid)) {
      throw new HttpsError('not-found', 'This connection is unavailable.');
    }
    const targetIndex = friendship.members.findIndex((member) => member !== uid);
    const ref = db.collection('safetyReports').doc([id, uid, reason].join(':'));
    if ((await tx.get(ref)).exists) return;
    const now = Date.now();
    tx.create(ref, {
      reporterUid: uid,
      reportedUid: friendship.members[targetIndex],
      displayName: friendship.names[targetIndex],
      reason,
      createdAt: Timestamp.fromMillis(now),
      purgeAfter: Timestamp.fromMillis(now + 90 * 24 * 60 * 60_000),
    });
  });
}

async function setAvailability(uid, activity, minutes) {
  if (activity !== null && (!activities.has(activity) || !durations.has(minutes))) {
    throw new HttpsError('invalid-argument', 'Choose an activity and duration.');
  }
  await db.runTransaction(async (tx) => {
    await activeProfile(tx, uid);
    if (activity === null) {
      tx.delete(status(uid));
      return;
    }
    tx.set(status(uid), {
      activity,
      expiresAt: Timestamp.fromMillis(Date.now() + minutes * 60_000),
    });
  });
}

async function deleteAccount(uid, authTime) {
  if (typeof authTime !== 'number' || Date.now() / 1000 - authTime > 300) {
    throw new HttpsError('failed-precondition', 'Confirm your password to delete your account.');
  }
  await db.runTransaction(async (tx) => {
    const ref = profile(uid);
    const data = (await tx.get(ref)).data();
    tx.delete(status(uid));
    if (data?.code) tx.delete(invite(data.code));
    tx.set(ref, {deleting: true});
  });
  const related = db.collection('connections').where('members', 'array-contains', uid);
  for (;;) {
    const page = await related.limit(400).get();
    if (page.empty) break;
    const batch = db.batch();
    for (const doc of page.docs) batch.delete(doc.ref);
    await batch.commit();
  }
  try {
    await getAuth().deleteUser(uid);
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
  }
  // Keep the empty marker until previously issued ID tokens have expired.
  await profile(uid).set({
    deleting: true,
    purgeAfter: Timestamp.fromMillis(Date.now() + 2 * 60 * 60_000),
  });
}

exports.updateWeTime = onCall({
  maxInstances: 5,
  serviceAccount: process.env.WETIME_RUNTIME_SERVICE_ACCOUNT,
}, async ({auth, data}) => {
  if (!auth || auth.token.firebase?.sign_in_provider !== 'password') {
    throw new HttpsError('unauthenticated', 'Sign in to WeTime first.');
  }
  const uid = auth.uid;
  switch (data?.action) {
    case 'saveProfile': await saveProfile(uid, data.name, data.guidelinesAccepted); break;
    case 'acceptGuidelines': await acceptGuidelines(uid); break;
    case 'rotateInvite': await rotateInvite(uid); break;
    case 'requestFriend': await requestFriend(uid, data.code); break;
    case 'accept':
    case 'remove':
    case 'block': await changeConnection(uid, data.id, data.action); break;
    case 'report': await reportConnection(uid, data.id, data.reason); break;
    case 'setAvailability': await setAvailability(uid, data.activity, data.minutes); break;
    case 'deleteAccount': await deleteAccount(uid, auth.token.auth_time); break;
    default: throw new HttpsError('invalid-argument', 'Unknown action.');
  }
  return {ok: true};
});
