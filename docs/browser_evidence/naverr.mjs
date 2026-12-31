// Navigate a tab and print console + exception events (no eval needed).
const [tabId, url, waitMs] = process.argv.slice(2);
const list = await (await fetch('http://127.0.0.1:9228/json/list')).json();
const tab = list.find((t) => t.id === tabId);
const ws = new WebSocket(tab.webSocketDebuggerUrl);
let id = 0; const pending = new Map();
const send = (method, params = {}) => new Promise((res, rej) => { const i = ++id; pending.set(i, { res, rej }); ws.send(JSON.stringify({ id: i, method, params })); });
await new Promise((r) => ws.addEventListener('open', r));
ws.addEventListener('message', (e) => {
  const m = JSON.parse(e.data);
  if (m.id && pending.has(m.id)) { const p = pending.get(m.id); pending.delete(m.id); m.error ? p.rej(new Error(JSON.stringify(m.error))) : p.res(m.result); }
  else if (m.method === 'Runtime.exceptionThrown') console.log('EXC:', (m.params.exceptionDetails.exception?.description || m.params.exceptionDetails.text).slice(0, 500));
  else if (m.method === 'Runtime.consoleAPICalled') console.log('CON:', m.params.type, m.params.args.map((a) => a.value ?? a.description).join(' ').slice(0, 300));
  else if (m.method === 'Log.entryAdded') console.log('LOG:', m.params.entry.level, m.params.entry.text.slice(0, 300));
});
await send('Runtime.enable');
await send('Log.enable');
await send('Page.enable');
await send('Page.navigate', { url });
await new Promise((r) => setTimeout(r, Number(waitMs)));
console.log('done waiting');
process.exit(0);
