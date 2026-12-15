import test from 'node:test';
import assert from 'node:assert/strict';
import { verifiedUser, proofImage } from '../src/auth.mjs';

test('authentication does not trust arbitrary client user ids', async()=> {
  await assert.rejects(()=>verifiedUser('',{url:'https://example.com',key:'public'}),e=>e.status===401);
  await assert.rejects(()=>verifiedUser('fake',{url:'https://example.com',key:'public'},async()=>({ok:false})),e=>e.status===401);
});
test('payment proof rejects executable content and oversized files',()=> {
  assert.throws(()=>proofImage(Buffer.from('<script>alert(1)</script>').toString('base64')));
  assert.throws(()=>proofImage(Buffer.alloc(2097153).toString('base64')));
  const png=Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),Buffer.alloc(8)]);
  assert.equal(proofImage(png.toString('base64')).mime,'image/png');
});
