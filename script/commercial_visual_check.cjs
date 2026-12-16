// CI-only: Chrome's DevTools protocol, no third-party packages or production login.
const {spawn} = require('node:child_process');
const {mkdtempSync, mkdirSync, writeFileSync, rmSync} = require('node:fs');
const {tmpdir} = require('node:os');
const {join} = require('node:path');
const assert = require('node:assert/strict');
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
const profile = mkdtempSync(join(tmpdir(), 'lm-visual-'));
const chrome = spawn(process.env.CHROME_BIN, ['--headless','--no-sandbox','--disable-gpu','--disable-dev-shm-usage','--remote-debugging-port=9222','--user-data-dir='+profile,'about:blank'], {stdio:'ignore'});
const base = 'http://127.0.0.1:3000';
const production = 'https://limpiomarket.vercel.app';
let socket, sequence = 0;
const pending = new Map();
async function poll(fn, message, attempts=80) {
  for(let i=0;i<attempts;i++){try {let value=await fn(); if(value) return value;}catch{} await sleep(250);}
  throw Error(message);
}
function command(method, params={}) {
  const id=++sequence;
  return new Promise((resolve,reject)=>{
    const timeout=setTimeout(()=>{pending.delete(id);reject(Error('Timeout '+method));},20000);
    pending.set(id,{resolve:v=>{clearTimeout(timeout);resolve(v)},reject:e=>{clearTimeout(timeout);reject(e)}});
    socket.send(JSON.stringify({id,method,params}));
  });
}
async function evaluate(expression) {
  const result=await command('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});
  if(result.exceptionDetails) throw Error(result.exceptionDetails.text);
  return result.result.value;
}
async function navigate(url, selector) {
  await command('Page.navigate',{url});
  await poll(()=>evaluate(`location.href.startsWith(${JSON.stringify(url)}) && document.readyState !== 'loading' && !!document.querySelector(${JSON.stringify(selector)})`), 'Page not ready: '+url);
}
async function size(width) {
  await command('Emulation.setDeviceMetricsOverride',{width,height:width===390?844:900,deviceScaleFactor:1,mobile:width===390,screenWidth:width,screenHeight:width===390?844:900});
}
async function inspect(name,width,strict) {
  await evaluate(`(async()=>{const imgs=[...document.images];imgs.forEach(i=>i.loading='eager');await Promise.race([Promise.allSettled(imgs.map(i=>i.decode())),new Promise(r=>setTimeout(r,6000))]);window.scrollTo(0,0)})()`);
  const metrics=await evaluate(`(()=>{const root=document.querySelector('.lm-commercial-home');const rails=[...root.querySelectorAll('.goods')];const firstBanner=root.querySelector('.lm-responsive-campaigns article:not([hidden]) img')||root.querySelector('.launch img');return {width:innerWidth,height:document.documentElement.scrollHeight,headings:[...root.querySelectorAll('h2')].map(x=>x.textContent.trim()),categories:root.querySelectorAll('.lm-category-rail .tile').length,stores:root.querySelectorAll('.lm-store-section .tile').length,footer:document.querySelectorAll('.lm-footer-grid > div').length,visible:rails.map(r=>{const rr=r.getBoundingClientRect();return [...r.querySelectorAll('article')].filter(c=>{const b=c.getBoundingClientRect();return b.left>=rr.left-1&&b.right<=rr.right+1&&b.top<rr.top+5}).length}),banner:firstBanner?{loaded:firstBanner.complete&&firstBanner.naturalWidth>0,ratio:firstBanner.naturalWidth/firstBanner.naturalHeight}:null,secondary:root.querySelectorAll('.lm-secondary-grid>*').length,missingImages:[...root.querySelectorAll('img')].filter(i=>!i.complete||!i.naturalWidth).length}})()`);
  console.log('VISUAL',name,width,JSON.stringify(metrics));
  if(strict){
    assert.equal(metrics.width,width);assert.equal(metrics.categories,10);assert.equal(metrics.stores,12);assert.equal(metrics.footer,4);
    assert.equal(metrics.visible.length,4);
    if(width===390) assert.deepEqual(metrics.visible,[2,2,2,2]);
    assert.equal(metrics.secondary,2);
  }
  const {cssContentSize}=await command('Page.getLayoutMetrics');
  const shot=await command('Page.captureScreenshot',{format:'png',captureBeyondViewport:true,clip:{x:0,y:0,width,height:Math.ceil(cssContentSize.height),scale:1}});
  writeFileSync(`commercial-evidence/${name}-${width}.png`,Buffer.from(shot.data,'base64'));
  return metrics;
}
(async()=>{
  mkdirSync('commercial-evidence',{recursive:true});
  const target=await poll(async()=>{const r=await fetch('http://127.0.0.1:9222/json/list');return (await r.json()).find(t=>t.type==='page');},'Chrome unavailable');
  socket=new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((resolve,reject)=>{socket.addEventListener('open',resolve,{once:true});socket.addEventListener('error',reject,{once:true})});
  socket.addEventListener('message',e=>{const data=JSON.parse(e.data);const p=pending.get(data.id);if(p){pending.delete(data.id);data.error?p.reject(Error(data.error.message)):p.resolve(data.result)}});
  await command('Page.enable');await command('Runtime.enable');
  for(const width of [1440,390]){
    await size(width);
    await navigate(production+'/', '.lm-commercial-home');
    await inspect('public-production',width,false);
    await navigate(base+'/', '.lm-commercial-home');
    const home=await inspect('home-isolated',width,true);
    await navigate(base+'/users/sign_in','input[name="user[email]"]');
    await evaluate(`(()=>{const email=document.querySelector('input[name="user[email]"]');const password=document.querySelector('input[name="user[password]"]');email.value='visual-admin@example.test';password.value=${JSON.stringify(process.env.VISUAL_TEST_PASSWORD)};email.form.requestSubmit();return true})()`);
    await poll(()=>evaluate("!location.pathname.includes('/users/sign_in') && document.readyState !== 'loading'"),'Isolated admin login failed');
    await navigate(base+'/admin/vista-comercial','.lm-commercial-home');
    const preview=await inspect('admin-preview-isolated',width,true);
    assert.deepEqual(preview.headings,home.headings);
    assert.deepEqual(preview.visible,home.visible);
    // Clear local browser cookies before checking the guest Home at the next width.
    await command('Network.clearBrowserCookies');
  }
})().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>{socket?.close();chrome.kill();setTimeout(()=>{try{rmSync(profile,{recursive:true,force:true})}catch{}},500)});
