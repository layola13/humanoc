// Sequence on ONE tab and ONE WebSocket: navigate, poll a value until the
// renderer answers, capture, mutate, capture again. No second tab can
// answer for it, so the two captures are the same scene.
//
//   node capture_seq.mjs <url> <out1.png> <expr> <mutateExpr> <out2.png>
import fs from 'fs';
import crypto from 'crypto';

const [url, out1, expr, mutate, out2] = process.argv.slice(2);
const port = process.env.CDP_PORT || '9230';
const md5 = (file) => crypto.createHash('md5').update(fs.readFileSync(file)).digest('hex');
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const tab = await (await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, { method: 'PUT' })).json();
const ws = new WebSocket(tab.webSocketDebuggerUrl);
let id = 0;
const pending = new Map();
const send = (method, params = {}) => new Promise((res, rej) => {
  const i = ++id;
  pending.set(i, { res, rej });
  ws.send(JSON.stringify({ id: i, method, params }));
});
const withTimeout = (p, ms) => Promise.race([p, new Promise((_, rej) => setTimeout(() => rej(new Error('timeout')), ms))]);
await new Promise((r) => ws.addEventListener('open', r));
ws.addEventListener('message', (e) => {
  const m = JSON.parse(e.data);
  if (m.id && pending.has(m.id)) {
    const p = pending.get(m.id);
    pending.delete(m.id);
    m.error ? p.rej(new Error(JSON.stringify(m.error))) : p.res(m.result);
  } else if (m.method === 'Runtime.exceptionThrown') {
    console.log('EXCEPTION:', (m.params.exceptionDetails.exception?.description || m.params.exceptionDetails.text).slice(0, 300));
  }
});
await send('Page.enable');
await send('Runtime.enable');
await withTimeout(send('Page.navigate', { url }), 10000).catch(() => console.log('navigate did not answer, going on'));
// The renderer only answers between frames: retry with short timeouts.
const evaluate = async (expression, tries = 8) => {
  for (let i = 0; i < tries; i++) {
    await sleep(1200);
    const r = await withTimeout(send('Runtime.evaluate', { expression, returnByValue: true }), 3000).catch(() => null);
    if (r && r.result) return r.result.value;
  }
  return 'NO ANSWER';
};
const capture = async (file) => {
  const shot = await withTimeout(send('Page.captureScreenshot', { format: 'png', fromSurface: false }), 20000);
  fs.writeFileSync(file, Buffer.from(shot.data, 'base64'));
  return md5(file);
};
console.log('READ:', JSON.stringify(await evaluate(expr)));
const h1 = await capture(out1);
console.log('SHOT1', out1, h1);
console.log('MUTATE:', JSON.stringify(await evaluate(mutate)));
await sleep(2500);
const h2 = await capture(out2);
console.log('SHOT2', out2, h2, h1 === h2 ? 'IDENTICAL' : 'DIFFERENT');
await fetch(`http://127.0.0.1:${port}/json/close/${tab.id}`).catch(() => {});
process.exit(0);
