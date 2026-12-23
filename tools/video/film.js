// node film.js <work dir> <out dir> [first last step] - edits the filmed scenes (edit.js) into numbered 1080p frames
const {chromium}=require('playwright'),fs=require('fs'),path=require('path'),http=require('http');
const [,,W,OUT,A='0',Z='1800',STEP='1']=process.argv, R=path.join(__dirname,'../..'), JOBS=+process.env.JOBS||4; fs.mkdirSync(OUT,{recursive:true});
const ids={},scenes={},src=fs.readFileSync(R+'/tools/dev/shot/draw.js','utf8');
for(const s of fs.readdirSync(W)){const d=`${W}/${s}/dump.txt`;if(!fs.existsSync(d))continue;Object.assign(ids,JSON.parse(fs.readFileSync(`${W}/${s}/ids.json`)));scenes[s]=fs.readFileSync(d,'utf8').split('\n').filter(l=>l[0]=='@').map(l=>{const p=l.split('\t');return `[${p[1]},${p[2]}]`})}
const dirs=[R+'/art/sheets',R+'/art/px',R+'/art/fonts',R+'/art'],find=n=>dirs.map(d=>`${d}/${n}.png`).find(p=>fs.existsSync(p));
// the UI drawing code is the one from the screenshot tool
const core=src.slice(src.indexOf(' const rgb='),src.indexOf(' return scenes.map'))+src.slice(src.indexOf(' const kid='),src.indexOf(' guis.forEach(o=>kids')).replace(/bold \$\{s\}px "Courier New",monospace/,'${s}px PS').replace(/bold \$\{o\.TextSize\|\|14\}px "Courier New",monospace/,'${o.TextSize||14}px PS').replace('function draw(o,pw,ph,fix){','function draw(o,pw,ph,fix){if(o.Name=="World"&&o.ch.some(c=>c.Name=="Picks"))BT=g.getTransform();');
const page=`<body style="margin:0;background:#000"><style>@font-face{font-family:PS;src:url(/font/ps)}@font-face{font-family:BG;src:url(/font/bg)}</style><script>
const SW=1920,SH=1080,im={},small={};let g,BT;const setG=x=>g=x;
${core}
const N=${JSON.stringify(Object.fromEntries(Object.entries(scenes).map(([k,v])=>[k,v.length])))};
</script><script src="/edit.js"></script><script>
const load=(k,u)=>im[k]?0:im[k]=new Promise(r=>{const i=new Image;i.onload=()=>{im[k]=i;r()};i.onerror=()=>{delete im[k];r()};i.src=u});
const need=o=>{const L=[];(function f(o){if(o.Image&&!(o.Image in im))L.push(load(o.Image,'/id/'+encodeURIComponent(o.Image)));o.ch.forEach(f)})(o);return L};
async function sceneFrame(s,i){i=Math.max(0,Math.min(N[s]-1,Math.floor(i)));const [m,G]=await(await fetch('/f/'+s+'/'+i)).json();const L=G.flatMap(need);await Promise.all(L);await Promise.all(Object.values(im).filter(x=>x instanceof Promise));return [m,G]}
async function boot(){await Promise.all([document.fonts.load('20px PS'),document.fonts.load('20px BG'),...ASSETS.map(([k,u])=>load(k,u))])}
async function shoot(n){const c=await frame(n);const b=await new Promise(r=>c.toBlob(r,'image/jpeg',.95));await fetch('/out/'+n,{method:'POST',body:b})}
</script></body>`;
const send=(r,f)=>fs.existsSync(f)?r.end(fs.readFileSync(f)):(r.statusCode=404,r.end());
const srv=http.createServer((q,r)=>{const u=decodeURIComponent(q.url);
 if(u=='/')return r.setHeader('content-type','text/html'),r.end(page); if(u=='/edit.js')return send(r,__dirname+'/edit.js');
 if(u=='/font/ps')return send(r,W+'/../ps2p/package/files/press-start-2p-latin-400-normal.woff2'); if(u=='/font/bg')return send(r,R+'/art/fonts/Bungee-Regular.ttf');
 if(u.startsWith('/id/')){const k=u.slice(4);let n=k.includes('@')?k.split('@')[1]:ids[k];if(n=='font_glyphs')n='glyphs';return send(r,n&&find(n)||'?')}
 if(u.startsWith('/hero/'))return send(r,W+'/../hero/'+u.slice(6)); if(u.startsWith('/promo/'))return send(r,W+'/../../promofinal'+u); if(u.startsWith('/art/'))return send(r,R+u);
 if(u.startsWith('/f/')){const [,,s,i]=u.split('/');return r.end(scenes[s][+i])}
 if(u.startsWith('/out/')){const b=[];q.on('data',d=>b.push(d));return q.on('end',()=>{fs.writeFileSync(`${OUT}/${String(u.slice(5)).padStart(5,'0')}.jpg`,Buffer.concat(b));r.end()})}
 r.statusCode=404;r.end()}).listen(0,async()=>{const L=[];for(let i=+A;i<+Z;i+=+STEP)L.push(i);let k=0;const t0=Date.now();
 await Promise.all([...Array(JOBS)].map(async()=>{const b=await chromium.launch(),p=await b.newPage();p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',m=>m.type()=='error'||console.log(m.text()));await p.goto(`http://127.0.0.1:${srv.address().port}/`);await p.evaluate('boot()');
  while(k<L.length){const n=L[k++];await p.evaluate(`shoot(${n})`).catch(e=>console.log(n,e.message.slice(0,300)))}await b.close()}));
 console.log('frames',L.length,((Date.now()-t0)/1000).toFixed(1)+'s');srv.close();process.exit()});
