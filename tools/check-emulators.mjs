import assert from 'node:assert/strict';

const project = 'demo-wetime';
const auth = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1';
const firestore = `http://127.0.0.1:8080/v1/projects/${project}/databases/(default)/documents`;
const callable = `http://127.0.0.1:5001/${project}/us-central1/updateWeTime`;
const nonce = Date.now();

async function request(url, {method = 'GET', token, payload, expected = 200} = {}) {
  const response = await fetch(url, {
    method,
    headers: {
      ...(token && {Authorization: `Bearer ${token}`}),
      ...(payload && {'Content-Type': 'application/json'}),
    },
    ...(payload && {body: JSON.stringify(payload)}),
  });
  const body = await response.json();
  assert.equal(response.status, expected, `${method} ${url}: ${JSON.stringify(body)}`);
  return body;
}

const create = (name) => request(`${auth}/accounts:signUp?key=demo`, {
  method: 'POST',
  payload: {email: `${name}-${nonce}@example.test`, password: 'local-test-only', returnSecureToken: true},
});
const change = (user, action, data = {}, expected = 200) => request(callable, {
  method: 'POST', token: user?.idToken, payload: {data: {action, ...data}}, expected,
});
const read = (user, path, expected = 200) => request(`${firestore}/${path}`, {token: user?.idToken, expected});

const [alex, maya, jules] = await Promise.all(['alex', 'maya', 'jules'].map(create));
await Promise.all([[alex, 'Alex'], [maya, 'Maya'], [jules, 'Jules']]
  .map(([user, name]) => change(user, 'saveProfile', {name})));
const mayaProfile = () => read(maya, `profiles/${maya.localId}`);
assert.equal((await mayaProfile()).fields.guidelinesAccepted.booleanValue, false);
await change(maya, 'acceptGuidelines');
assert.equal((await mayaProfile()).fields.guidelinesAccepted.booleanValue, true);
const oldCode = (await mayaProfile()).fields.code.stringValue;
await change(maya, 'rotateInvite');
const code = (await mayaProfile()).fields.code.stringValue;
assert.notEqual(oldCode, code);
await read(alex, `profiles/${maya.localId}`, 403);
await read(alex, `invites/${code}`, 403);
await change(alex, 'requestFriend', {code: oldCode}, 404);
await change(alex, 'requestFriend', {code});
const id = [alex.localId, maya.localId].sort().join('~');
const connection = `connections/${id}`;
const report = `safetyReports/${id}:${maya.localId}:childSafety`;
await change(jules, 'report', {id, reason: 'childSafety'}, 404);
await change(maya, 'report', {id, reason: 'unsupported'}, 400);
await change(maya, 'report', {id, reason: 'childSafety'});
await read(maya, report, 403);
await read(alex, report, 403);
const firstReport = await request(`${firestore}/${report}`, {token: 'owner'});
assert.equal(firstReport.fields.reportedUid.stringValue, alex.localId);
await change(maya, 'report', {id, reason: 'childSafety'});
assert.equal((await request(`${firestore}/${report}`, {token: 'owner'})).updateTime, firstReport.updateTime);
const status = `availability/${alex.localId}`;
await change(alex, 'setAvailability', {activity: 'coffee', minutes: 60});
await read(maya, status, 403);
await change(alex, 'accept', {id}, 400);
await change(maya, 'accept', {id});
assert.equal((await read(maya, connection)).fields.state.stringValue, 'accepted');
const active = await read(maya, status);
assert.equal(active.fields.activity.stringValue, 'coffee');
const remaining = Date.parse(active.fields.expiresAt.timestampValue) - Date.now();
assert.ok(remaining > 59 * 60_000 && remaining <= 60 * 60_000);
await read(jules, status, 403);
await read(null, status, 403);
await request(`${firestore}/${status}`, {method: 'DELETE', token: alex.idToken, expected: 403});
await change(alex, 'setAvailability', {activity: 'coffee', minutes: 999}, 400);
await change(alex, 'setAvailability', {activity: null});
await read(maya, status, 404);
await change(alex, 'setAvailability', {activity: 'walk', minutes: 30});
await change(maya, 'block', {id});
await read(maya, status, 403);
await change(alex, 'requestFriend', {code}, 404);
await change(alex, 'remove', {id}, 403);
await change(maya, 'remove', {id});
await change(alex, 'requestFriend', {code});
await change(maya, 'accept', {id});
await change(alex, 'deleteAccount');
await read(maya, status, 403);
await read(maya, connection, 403);
await change(alex, 'saveProfile', {name: 'Alex'}, 409);
await request(`${auth}/accounts:signInWithPassword?key=demo`, {
  method: 'POST', payload: {email: `alex-${nonce}@example.test`, password: 'local-test-only'}, expected: 400,
});
await change(maya, 'deleteAccount');
await change(jules, 'deleteAccount');
console.log('Firebase emulator flow passed (requests, availability, access rules, blocking and deletion).');
