import assert from 'node:assert/strict';
import { before, test } from 'node:test';

const project = 'demo-miaged';
const database = `projects/${project}/databases/(default)`;
const authUrl = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1';
const firestoreUrl = `http://127.0.0.1:8080/v1/${database}/documents`;
const articleId = 'demo-01-tshirt-ecru';
const password = 'mvp-test-123';
const runId = Date.now();
let alice;
let bob;

async function auth(action, email) {
  const response = await fetch(`${authUrl}/accounts:${action}?key=demo-key`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
  });
  return { status: response.status, body: await response.json() };
}

async function document(path, user, method = 'GET', body) {
  return fetch(`${firestoreUrl}${path}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(user && { Authorization: `Bearer ${user.idToken}` }),
    },
    body: body && JSON.stringify(body),
  });
}

function cartWrite(uid, clothingId) {
  return {
    writes: [{
      update: {
        name: `${database}/documents/users/${uid}/cart/${clothingId}`,
        fields: {},
      },
      updateTransforms: [{ fieldPath: 'addedAt', setToServerValue: 'REQUEST_TIME' }],
    }],
  };
}

before(async () => {
  const emailAlice = `alice-${runId}@example.test`;
  const registeredAlice = await auth('signUp', emailAlice);
  const registeredBob = await auth('signUp', `bob-${runId}@example.test`);
  assert.equal(registeredAlice.status, 200);
  assert.equal(registeredBob.status, 200);
  const signedInAlice = await auth('signInWithPassword', emailAlice);
  assert.equal(signedInAlice.status, 200);
  alice = signedInAlice.body;
  bob = registeredBob.body;
  assert.notEqual(alice.localId, bob.localId);
});

test('authentification valide et refus d’un compte inconnu', async () => {
  const unknown = await auth('signInWithPassword', `inconnu-${runId}@example.test`);
  assert.equal(unknown.status, 400);
  assert.ok(alice.idToken);
});

test('catalogue de 12 photos lisible uniquement après authentification', async () => {
  assert.equal((await document('/clothes')).status, 403);
  for (const user of [alice, bob]) {
    const response = await document('/clothes', user);
    assert.equal(response.status, 200);
    const { documents } = await response.json();
    assert.equal(documents.length, 12);
    for (const { fields } of documents) {
      const image = Buffer.from(fields.image.bytesValue, 'base64');
      assert.equal(image.readUInt16BE(0), 0xffd8);
      assert.ok(image.length <= 250 * 1024);
      assert.ok(Number(fields.price.integerValue) > 0);
    }
  }
  assert.equal((await document(`/clothes/${articleId}`, alice, 'DELETE')).status, 403);
});

test('profils privés avec validation du code postal et rejet du champ password', async () => {
  const profile = (city, zip) => ({
    fields: {
      city: { stringValue: city },
      postalCode: { stringValue: zip },
      address: { stringValue: '10 rue du Test' },
      birthday: { stringValue: '2000-08-10' },
    },
  });
  const alicePath = `/users/${alice.localId}`;
  const bobPath = `/users/${bob.localId}`;

  assert.equal((await document(alicePath, alice, 'PATCH', profile('Nice', '06000'))).status, 200);
  assert.equal((await document(bobPath, bob, 'PATCH', profile('Paris', '75001'))).status, 200);
  assert.equal((await document(bobPath, bob, 'PATCH', profile('Paris', '75A01'))).status, 403);
  const invalid = profile('Nice', '06000');
  invalid.fields.password = { stringValue: 'interdit' };
  assert.equal((await document(alicePath, alice, 'PATCH', invalid)).status, 403);
  assert.equal((await document(alicePath, bob)).status, 403);
  assert.equal((await document(alicePath, bob, 'PATCH', profile('Paris', '75001'))).status, 403);
  assert.equal((await document(bobPath, alice)).status, 403);
  assert.equal((await document('/users', alice)).status, 403);
  assert.equal((await (await document(alicePath, alice)).json()).fields.postalCode.stringValue, '06000');
  assert.equal((await (await document(bobPath, bob)).json()).fields.city.stringValue, 'Paris');
});

test('paniers séparés, ajout sans doublon, retrait et accès croisés refusés', async () => {
  const aliceCart = `/users/${alice.localId}/cart`;
  const bobCart = `/users/${bob.localId}/cart`;
  const aliceWrite = cartWrite(alice.localId, articleId);
  for (let attempt = 0; attempt < 2; attempt++) {
    assert.equal((await document(':commit', alice, 'POST', aliceWrite)).status, 200);
  }
  const ownCart = await (await document(aliceCart, alice)).json();
  assert.equal(ownCart.documents.length, 1);
  assert.equal((await document(aliceCart, bob)).status, 403);
  assert.equal((await document(`${aliceCart}/${articleId}`, bob)).status, 403);
  assert.equal((await document(':commit', bob, 'POST', aliceWrite)).status, 403);
  assert.equal((await document(`${aliceCart}/${articleId}`, bob, 'DELETE')).status, 403);
  assert.equal((await document(':commit', alice, 'POST', cartWrite(alice.localId, 'absent'))).status, 403);
  assert.equal((await (await document(bobCart, bob)).json()).documents, undefined);

  assert.equal((await document(':commit', bob, 'POST', cartWrite(bob.localId, articleId))).status, 200);
  assert.equal((await document(`${aliceCart}/${articleId}`, alice, 'DELETE')).status, 200);
  assert.equal((await (await document(aliceCart, alice)).json()).documents, undefined);
  assert.equal((await (await document(bobCart, bob)).json()).documents.length, 1);
});
