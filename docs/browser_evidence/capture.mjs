// One-shot browser capture: open a fresh tab at the url, wait, read a
// value, optionally run a mutation, wait, capture the tab's pixels
// (CDP fromSurface:false -- the only capture that returns on a page
// whose render loop never idles), close the tab and print the md5 of
// both captures. Same tab for the read and the shot, so no other tab
// can answer for it.
//
//   node capture.mjs <url> <out.png> [waitMs] [expr] [mutateExpr] [out2.png]
import fs from 'fs';
import crypto from 'crypto';

const [url, out, waitMs = '4000', expr = '1', mutate = '', out2 = ''] = process.argv.slice(2);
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
const withTimeout = (promise, ms, what) => Promise.race([
  promise, new Promise((_, rej) => setTimeout(() => rej(new Error(what + ' timeout')), ms))
]);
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
await withTimeout(send('Page.navigate', { url }), 10000, 'navigate').catch((e) => console.log('nav:', String(e)));
await sleep(Number(waitMs));
const evaluate = async (expression) => {
  const r = await withTimeout(send('Runtime.evaluate', { expression, returnByValue: true }), 10000, 'eval').catch((e) => ({ error: String(e) }));
  return r.result ? r.result.value : r;
};
if (expr !== '1' || mutate) console.log('READ:', JSON.stringify(await evaluate(expr)));
const capture = async (file) => {
  const shot = await withTimeout(send('Page.captureScreenshot', { format: 'png', fromSurface: false }), 20000, 'capture');
  fs.writeFileSync(file, Buffer.from(shot.data, 'base64'));
  return md5(file);
};
const h1 = await capture(out);
console.log('SHOT1', out, h1);
if (mutate && out2) {
  console.log('MUTATE:', JSON.stringify(await evaluate(mutate)));
  await sleep(2500);
  const h2 = await capture(out2);
  console.log('SHOT2', out2, h2, h1 === h2 ? 'IDENTICAL' : 'DIFFERENT');
}
await fetch(`http://127.0.0.1:${port}/json/close/${tab.id}`).catch(() => {});
process.exit(0);
