// Navigate a tab by id and poll a value with short per-call timeouts
// (the renderer answers between frames, so eval must be retried).
const [tabId, url, expr, tries = '10'] = process.argv.slice(2);
const port = process.env.CDP_PORT || '9230';
const list = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
const tab = list.find((t) => t.id === tabId);
const ws = new WebSocket(tab.webSocketDebuggerUrl);
let id = 0; const pending = new Map();
const send = (method, params = {}) => new Promise((res, rej) => { const i = ++id; pending.set(i, { res, rej }); ws.send(JSON.stringify({ id: i, method, params })); });
const withTimeout = (p, ms) => Promise.race([p, new Promise((_, rej) => setTimeout(() => rej(new Error('timeout')), ms))]);
await new Promise((r) => ws.addEventListener('open', r));
ws.addEventListener('message', (e) => { const m = JSON.parse(e.data); if (m.id && pending.has(m.id)) { const p = pending.get(m.id); pending.delete(m.id); m.error ? p.rej(new Error(JSON.stringify(m.error))) : p.res(m.result); } });
await send('Page.enable');
await send('Page.navigate', { url }).catch(() => {});
for (let i = 0; i < Number(tries); i++) {
  await new Promise((r) => setTimeout(r, 1500));
  const r = await withTimeout(send('Runtime.evaluate', { expression: expr, returnByValue: true }), 3000).catch((e) => ({ error: String(e) }));
  console.log(i, JSON.stringify(r.result ? r.result.value : r));
  if (r.result && r.result.value !== undefined) break;
}
process.exit(0);
