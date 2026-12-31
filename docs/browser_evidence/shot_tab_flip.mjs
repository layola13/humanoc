// Capture a tab and write it upright: the CDP tab capture comes back
// with the picture vertically flipped, so rows are reversed here.
const [tabId, out] = process.argv.slice(2);
const port = process.env.CDP_PORT || '9230';
const list = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
const tab = list.find((t) => t.id === tabId);
const ws = new WebSocket(tab.webSocketDebuggerUrl);
let id = 0; const pending = new Map();
const send = (method, params = {}) => new Promise((res, rej) => { const i = ++id; pending.set(i, { res, rej }); ws.send(JSON.stringify({ id: i, method, params })); });
await new Promise((r) => ws.addEventListener('open', r));
ws.addEventListener('message', (e) => { const m = JSON.parse(e.data); if (m.id && pending.has(m.id)) { const p = pending.get(m.id); pending.delete(m.id); m.error ? p.rej(new Error(JSON.stringify(m.error))) : p.res(m.result); } });
await send('Emulation.setDeviceMetricsOverride', { width: Number(process.env.SHOT_W || 640), height: Number(process.env.SHOT_H || 800), deviceScaleFactor: 1, mobile: false });
await new Promise((r) => setTimeout(r, 2500));
const shot = await send('Page.captureScreenshot', { format: 'png', fromSurface: false });
const fs = await import('fs');
const zlib = await import('zlib');
const buf = Buffer.from(shot.data, 'base64');
// decode the PNG (8-bit RGB/RGBA)
let i = 8, idat = Buffer.alloc(0), w, h, ct, bd;
while (i < buf.length) {
  const len = buf.readUInt32BE(i); const typ = buf.toString('ascii', i+4, i+8); const d = buf.subarray(i+8, i+8+len);
  if (typ === 'IHDR') { w = d.readUInt32BE(0); h = d.readUInt32BE(4); bd = d[8]; ct = d[9]; }
  else if (typ === 'IDAT') idat = Buffer.concat([idat, d]);
  i += 12 + len;
}
const raw = zlib.inflateSync(idat);
const bpp = {0:1,2:3,4:2,6:4}[ct]; const stride = w * bpp;
const px = Buffer.alloc(h * stride); let prev = Buffer.alloc(stride); let pos = 0;
for (let y = 0; y < h; y++) {
  const f = raw[pos++]; const line = Buffer.from(raw.subarray(pos, pos + stride)); pos += stride;
  if (f === 1) for (let x = bpp; x < stride; x++) line[x] = (line[x] + line[x-bpp]) & 255;
  else if (f === 2) for (let x = 0; x < stride; x++) line[x] = (line[x] + prev[x]) & 255;
  else if (f === 3) for (let x = 0; x < stride; x++) line[x] = (line[x] + (((x >= bpp ? line[x-bpp] : 0) + prev[x]) >> 1)) & 255;
  else if (f === 4) for (let x = 0; x < stride; x++) { const a = x >= bpp ? line[x-bpp] : 0, b = prev[x], c = x >= bpp ? prev[x-bpp] : 0; const p = a + b - c; const pa = Math.abs(p-a), pb = Math.abs(p-b), pc = Math.abs(p-c); line[x] = (line[x] + (pa <= pb && pa <= pc ? a : pb <= pc ? b : c)) & 255; }
  line.copy(px, y * stride); prev = line;
}
// flip rows, re-encode RGB
const outRaw = Buffer.alloc(h * (1 + w * 3));
for (let y = 0; y < h; y++) {
  const o = y * (1 + w * 3); outRaw[o] = 0;
  px.copy(outRaw, o + 1, (h - 1 - y) * stride, (h - y) * stride, 0);
  if (bpp === 4) { // drop alpha: pack RGB
    for (let x = 0; x < w; x++) { const s = o + 1 + x*4; const t = o + 1 + x*3; outRaw[t] = outRaw[s]; outRaw[t+1] = outRaw[s+1]; outRaw[t+2] = outRaw[s+2]; }
  }
}
const table = []; for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; table[n] = c >>> 0; }
const crc = (b) => { let c = 0xffffffff; for (const x of b) c = table[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const chunk = (t, d) => { const l = Buffer.alloc(4); l.writeUInt32BE(d.length); const td = Buffer.concat([Buffer.from(t), d]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 2;
fs.writeFileSync(out, Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(outRaw)), chunk('IEND', Buffer.alloc(0))]));
console.log('shot (upright)', out, w, h, 'from colortype', ct);
process.exit(0);
