// Contact sheet of rendered frames, for checking a video without watching it.
// usage: node sheet.mjs framesDir out.png [cols=4] [width=400]
import { chromium } from 'playwright'; import fs from 'fs'; import path from 'path'; import os from 'os';
const [dir,out,cols='4',w='400']=process.argv.slice(2);
const fl=fs.readdirSync(dir).filter(f=>f.endsWith('.jpg')).sort();
const html=`<body style="margin:0;background:#222;display:grid;grid-template-columns:repeat(${cols},${w}px);gap:4px;font:14px monospace;color:#fff">`+fl.map(f=>`<div><img src="file://${path.resolve(dir,f)}" style="width:${w}px;display:block"><div>${f}</div></div>`).join('')+'</body>';
const tmp=path.join(os.tmpdir(),'jpv-sheet.html'); fs.writeFileSync(tmp,html);
const b=await chromium.launch(); const p=await b.newPage({viewport:{width:cols*(+w+4),height:400}});
await p.goto('file://'+tmp); await p.screenshot({path:out,fullPage:true}); await b.close(); console.log('wrote',out);
