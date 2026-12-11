// Renders a studio page (exposes window.render(t)) to 1920x1080 JPEG frames at 30fps.
// usage: node render.mjs studio.html outDir totalSec [frameList e.g. 30,120,450]
import { chromium } from 'playwright'; import fs from 'fs'; import path from 'path';
const [studio,out,total,only]=process.argv.slice(2);
const ONLY=only?only.split(',').map(Number):null;
fs.rmSync(out,{recursive:true,force:true}); fs.mkdirSync(out,{recursive:true});
const b=await chromium.launch();
const p=await (await b.newContext({viewport:{width:1280,height:720},deviceScaleFactor:1.5})).newPage();
const errs=[]; p.on('pageerror',e=>errs.push(e.message));
await p.goto('file://'+path.resolve(studio),{waitUntil:'networkidle'}); await p.evaluate(()=>document.fonts.ready);
if(errs.length){console.error('PAGE ERRORS:',errs);process.exit(1)}
const N=Math.round(+total*30);
for(let n=0;n<N;n++){ if(ONLY&&!ONLY.includes(n)) continue; await p.evaluate(t=>render(t),n/30);
  await p.screenshot({path:`${out}/f${String(n).padStart(5,'0')}.jpg`,type:'jpeg',quality:93});
  if(!ONLY&&n%150===0) console.log(`frame ${n}/${N}`); }
console.log('done'); await b.close();
