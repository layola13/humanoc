// Attach to a tab by id, evaluate an expression, with a hard timeout.
const [tabId, expr] = process.argv.slice(2);
const list = await (await fetch('http://127.0.0.1:9228/json/list')).json();
const tab = list.find((t) => t.id === tabId);
const ws = new WebSocket(tab.webSocketDebuggerUrl);
let id = 0; const pending = new Map();
const send = (method, params = {}) => new Promise((res, rej) => { const i = ++id; pending.set(i, { res, rej }); ws.send(JSON.stringify({ id: i, method, params })); });
await new Promise((r) => ws.addEventListener('open', r));
ws.addEventListener('message', (e) => {
  const m = JSON.parse(e.data);
  if (m.id && pending.has(m.id)) { const p = pending.get(m.id); pending.delete(m.id); m.error ? p.rej(new Error(JSON.stringify(m.error))) : p.res(m.result); }
});
const r = await Promise.race([
  send('Runtime.evaluate', { expression: expr, returnByValue: true }),
  new Promise((_, rej) => setTimeout(() => rej(new Error('eval timeout')), 8000))
]).catch((e) => ({ error: String(e) }));
console.log(JSON.stringify(r && r.result ? r.result.value : r));
process.exit(0);
