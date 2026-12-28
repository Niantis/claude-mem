// The /me page in a real Chrome at phone size: the dinosaur story, the film, and back.
const out = process.argv[2], tabs = await (await fetch('http://127.0.0.1:9333/json')).json();
const ws = new WebSocket(tabs.find(t => t.type === 'page').webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
let n = 0; const wait = new Map(), asked = [];
ws.onmessage = e => { const m = JSON.parse(e.data); if (m.id) wait.get(m.id)?.(m.result ?? m.error); else if (m.method === 'Network.requestWillBeSent') asked.push(new URL(m.params.request.url).host); };
const send = (method, params = {}) => new Promise(r => { wait.set(++n, r); ws.send(JSON.stringify({ id: n, method, params })); });
const js = async expression => (await send('Runtime.evaluate', { expression, awaitPromise: true, userGesture: true, returnByValue: true })).result?.value;
const nap = ms => new Promise(r => setTimeout(r, ms));
const shot = async name => { const { data } = await send('Page.captureScreenshot'); await Bun.write(`${out}/${name}.png`, Buffer.from(data, 'base64')); console.log('picture', name); };
await send('Page.enable'); await send('Network.enable');
const size = (width, height, mobile) => send('Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: 1, mobile });
for (const [name, w, h, mobile] of [['phone', 390, 844, true], ['desktop', 1280, 800, false]]) {
  await size(w, h, mobile); await send('Page.navigate', { url: 'http://localhost:39777/me' }); await nap(3500); await shot(`app-${name}-0`);
  console.log(name, 'asked before play:', [...new Set(asked)].join(', '));
  await js(`document.querySelector('[data-f="s-dinosaur-game"]').click()`); await nap(1500); await shot(`app-${name}-1-story`);
  await js(`document.querySelector('[data-v=film]').click()`); await nap(8000); await shot(`app-${name}-2-film`);
  console.log(name, 'asked after play:', [...new Set(asked)].join(', '));
  await js(`document.querySelector('.screen [data-v=x]').click()`); await nap(800); console.log(name, 'back on the story:', await js(`!!document.querySelector('.stage .words')&&!document.querySelector('iframe')`));
}
process.exit(0);
