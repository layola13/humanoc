// Capture an existing tab by id (CDP fromSurface:false, the only capture
// that returns on a page whose render loop never idles).
const [tabId, out] = process.argv.slice(2);
const port = process.env.CDP_PORT || '9230';
const list = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
const tab = list.find((t) => t.id === tabId);
const ws = new WebSocket(tab.webSocketDebuggerUrl);
let id = 0; const pending = new Map();
const send = (method, params = {}) => new Promise((res, rej) => { const i = ++id; pending.set(i, { res, rej }); ws.send(JSON.stringify({ id: i, method, params })); });
await new Promise((r) => ws.addEventListener('open', r));
ws.addEventListener('message', (e) => { const m = JSON.parse(e.data); if (m.id && pending.has(m.id)) { const p = pending.get(m.id); pending.delete(m.id); m.error ? p.rej(new Error(JSON.stringify(m.error))) : p.res(m.result); } });
const shot = await Promise.race([send('Page.captureScreenshot', { format: 'png', fromSurface: false }), new Promise((_, rej) => setTimeout(() => rej(new Error('capture timeout')), 20000))]);
const fs = await import('fs');
fs.writeFileSync(out, Buffer.from(shot.data, 'base64'));
console.log('shot', out);
process.exit(0);
