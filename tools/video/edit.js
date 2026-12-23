// THE EDIT. 128 BPM: 1 beat = 0.46875 s, 64 beats = 30 s. frame(n) draws master frame n (60 fps).
const BEAT=60/128,PI=Math.PI,cl=(x,a=0,b=1)=>Math.max(a,Math.min(b,x)),mix=(a,b,k)=>a+(b-a)*k,io=k=>(k=cl(k),k*k*(3-2*k)),out3=k=>1-(1-cl(k))**3,in3=k=>cl(k)**3,back=k=>(k=cl(k)-1,1+2.7*k*k*k+1.7*k*k),hash=n=>{const x=Math.sin(n*127.1)*43758.5;return x-Math.floor(x)};
const PET=['duckling','neondragon','cosmicwhale','prismphoenix','frostbear','glitchcat','sunlion'],PK=['wooden','iron','golden','diamond','cosmic','dragon','infinity'];
const ASSETS=[...'wooden iron golden diamond mythril cosmic dragon infinity plasma stone void omega starforged'.split(' ').map(n=>['H'+n,`/hero/pick_${n}_0.png`]),...['basic','gem','magma'].map(n=>['Eg'+n,`/hero/egg_${n}_0.png`]),...PET.flatMap(n=>[0,1,2,3,4,5,6,7].map(i=>[`P${n}${i}`,`/hero/pet_${n}_${i}.png`])),...[...Array(16)].map((_,i)=>['B'+i,`/hero/boss_5_${i}.png`]),...['gloomy','pixel','12','brainrot','orbit'].map(n=>['BO'+n,`/hero/boss_${n}_0.png`]),...['rain','boss','tiers'].flatMap(s=>['back','mid','text'].map(l=>[s+l,`/promo/${s}/${l}.png`]))];
const cv=(w=1920,h=1080)=>new OffscreenCanvas(w,h),main=document.createElement('canvas');main.width=1920;main.height=1080;const G=main.getContext('2d'),tmp=cv(),TG=tmp.getContext('2d'),lo=cv(480,270),LG=lo.getContext('2d');
// ---- the filmed game through a camera: x,y = board point in the middle of the picture, z = zoom
const base={};
async function game(s,i,c){const [m,A]=await sceneFrame(s,i);setG(TG);if(!base[s]){TG.setTransform(1,0,0,1,0,0);A.forEach(o=>kids(o,SW,SH));base[s]=BT}
 const b=base[s];if(typeof c=='function')c=c(m);const px=b.a*c.x+b.e,py=b.d*c.y+b.f,z=c.z||1;TG.setTransform(1,0,0,1,0,0);TG.imageSmoothingQuality='high';TG.fillStyle='#000';TG.fillRect(0,0,SW,SH);
 const k=c.par??.3,wz=1+(z-1)*k;for(const [j,o] of A.entries()){TG.setTransform(1,0,0,1,0,0);TG.translate(960,540);TG.rotate((c.r||0)*(j?1:.6));const q=j?z:wz;TG.scale(q,q);TG.translate(-960-(px-960)*(j?1:k)+(c.sx||0),-540-(py-540)*(j?1:k*.6));kids(o,SW,SH)}
 G.setTransform(1,0,0,1,0,0);if(c.filter)G.filter=c.filter;G.drawImage(tmp,0,0);G.filter='none';return {m,pt:(x,y)=>[960+z*(b.a*x+b.e-px),540+z*(b.d*y+b.f-py)],s:z*b.a}}
// ---- chunky 3D lettering
const COL={w:['#ffffff','#ffe9b8'],y:['#fff27a','#ffab12'],o:['#ffc24a','#ff5a1a'],r:['#ff8a7a','#f0203c'],c:['#c8fbff','#2ab8ff'],g:['#dcff8a','#36c93a'],p:['#ffc4ff','#d23cff']};
function cap(t,x,y,sz,o={}){const k=o.k??1;if(k<=0||!t)return;G.save();G.translate(x,y);G.rotate((o.rot||0)*PI/180);G.scale(k*(o.sx||1),k);G.globalAlpha=o.a??1;G.font=`${sz}px BG`;G.textAlign=o.align||'center';G.textBaseline='middle';G.lineJoin='round';
 const d=sz*.075;G.strokeStyle='#120a1e';G.fillStyle='#120a1e';G.shadowColor='rgba(0,0,0,.55)';G.shadowBlur=sz*.18;G.shadowOffsetY=sz*.12;G.lineWidth=sz*.2;G.strokeText(t,0,d);G.shadowColor='transparent';G.strokeText(t,0,0);for(let i=6;i>=1;i--){G.fillStyle=i>4?'#1a1030':'#4a2f28';G.fillText(t,0,d*i/6)}
 const c=o.c&&COL[o.c]||COL.w,q=G.createLinearGradient(0,-sz*.38,0,sz*.38);q.addColorStop(0,c[0]);q.addColorStop(.48,c[0]);q.addColorStop(.52,c[1]);q.addColorStop(1,c[1]);if(o.rainbow!=null){const w=G.measureText(t).width,h=G.createLinearGradient(-w/2,0,w/2,0);for(let i=0;i<=6;i++)h.addColorStop(i/6,`hsl(${(i*55+o.rainbow*360)%360} 95% 62%)`);G.fillStyle=h}else G.fillStyle=q;G.fillText(t,0,0);if(o.flash>0){G.globalAlpha=o.flash;G.fillStyle='#fff';G.fillText(t,0,0)}G.restore()}
// slam a word in: big -> normal in 7 frames, squash, small shake; leaves by flying off
function slam(t,b0,b1,B,x,y,sz,o={}){if(B<b0||B>=b1)return;const s=(B-b0)*BEAT,e=(b1-B)*BEAT,k=s<.12?mix(2.6,.92,in3(s/.12)):.92+.08*back((s-.12)/.16),x2=e<.1?in3(1-e/.1):0;cap(t,x+(o.dx||0)*x2*1800,y+Math.sin(s*60)*Math.max(0,.25-s)*40+(o.dy||0)*x2*900,sz,{...o,k:k*(1+.012*Math.sin(s*5))*(o.dx||o.dy?1:1-x2),a:cl(s/.05),flash:cl(1-(s-.1)/.14)*(s>.1),rot:(o.rot||0)+(s<.12?(1-s/.12)*(o.spin??-8):0)})}
const pic=(k,x,y,w,o={})=>{const I=im[k];if(!I||I instanceof Promise)return;const h=w*I.height/I.width;G.save();G.translate(x,y);G.rotate((o.rot||0)*PI/180);G.scale((o.k??1)*(o.fx||1),(o.k??1)*(o.sy||1));G.globalAlpha=o.a??1;if(o.filter)G.filter=o.filter;G.drawImage(I,-w/2,-h/2,w,h);G.restore()};
const flash=(a,c='#fff')=>{if(a<=0)return;G.save();G.setTransform(1,0,0,1,0,0);G.globalAlpha=cl(a);G.fillStyle=c;G.fillRect(0,0,SW,SH);G.restore()};
function glow(x,y,r,c,a){G.save();G.globalCompositeOperation='screen';const q=G.createRadialGradient(x,y,0,x,y,r);q.addColorStop(0,c);q.addColorStop(1,'transparent');G.globalAlpha=cl(a);G.fillStyle=q;G.fillRect(x-r,y-r,2*r,2*r);G.restore()}
function rays(x,y,c,a,rot,n=14,R=1500){G.save();G.translate(x,y);G.rotate(rot);G.globalCompositeOperation='screen';const q=G.createRadialGradient(0,0,60,0,0,R);q.addColorStop(0,c);q.addColorStop(1,'transparent');G.fillStyle=q;G.globalAlpha=cl(a);G.beginPath();for(let i=0;i<n;i++){const u=i/n*2*PI,w=PI/n*.5;G.moveTo(0,0);G.lineTo(Math.cos(u-w)*R,Math.sin(u-w)*R);G.lineTo(Math.cos(u+w)*R,Math.sin(u+w)*R)}G.fill();G.restore()}
function ring(x,y,r,w,c,a){if(a<=0)return;G.save();G.globalCompositeOperation='screen';G.globalAlpha=cl(a);G.strokeStyle=c;G.lineWidth=Math.max(.1,w);G.beginPath();G.arc(x,y,Math.max(0,r),0,7);G.stroke();G.restore()}
// gems and chips flying out of a point; pure function of time so any frame can be drawn alone
function burst(x,y,t,n,o={}){if(t<0||t>(o.life||1.1))return;const C=o.c||['#ffd23c','#ff7a1e','#fff3c0'];for(let i=0;i<n;i++){const a=hash(i+(o.s||0))*2*PI,v=(o.v||900)*(.35+.65*hash(i*3.3+1)),q=1-Math.exp(-3*t),X=x+Math.cos(a)*v*q/2.2,Y=y+Math.sin(a)*v*q/2.2+(o.g??900)*t*t/2,s=(o.z||16)*(.5+hash(i*7.7))*(1-t/(o.life||1.1));G.save();G.translate(X,Y);G.rotate(a+t*9*(hash(i)-.5));G.fillStyle=C[i%C.length];G.beginPath();G.moveTo(0,-s);G.lineTo(s*.7,0);G.lineTo(0,s);G.lineTo(-s*.7,0);G.fill();G.fillStyle='rgba(255,255,255,.5)';G.beginPath();G.moveTo(0,-s);G.lineTo(s*.7,0);G.lineTo(0,0);G.fill();G.restore()}}
function zoomBlur(a,z=1.12,x=960,y=540){if(a<=.02)return;TG.setTransform(1,0,0,1,0,0);TG.drawImage(main,0,0);G.save();G.setTransform(1,0,0,1,0,0);for(let i=1;i<=5;i++){const k=1+(z-1)*i/5*a;G.globalAlpha=.45/i**.5*a;G.drawImage(tmp,x-x*k,y-y*k,SW*k,SH*k)}G.restore()}
function whip(a){if(Math.abs(a)<.03)return;TG.setTransform(1,0,0,1,0,0);TG.drawImage(main,0,0);G.save();G.setTransform(1,0,0,1,0,0);for(let i=1;i<=7;i++){G.globalAlpha=1/(i+1);G.drawImage(tmp,a*i*34,0)}G.restore()}
const NEAR=['diamond','golden','cosmic','plasma','dragon','starforged','omega','void'];
// big out-of-focus pickaxes falling right past the lens
function lens(t,n,seed=0,a=1,sharp){for(let i=0;i<n;i++){const T=1.05+.5*hash(i+seed),u=((t+hash(i*5+seed)*T)%T)/T,sz=(sharp?300:430)*(.7+.7*hash(i*9+seed)),x=(i%2?1:0)*SW+(i%2?-1:1)*(40+hash(i*13+seed+Math.floor((t+hash(i*5+seed)*T)/T))*(sharp?560:360));pic('H'+NEAR[(i+seed)%8],x,-400+u*1900,sz,{rot:hash(i)*360+u*300,a,filter:sharp?'none':'blur(7px)'})}}
function finish(o={}){LG.globalCompositeOperation='copy';LG.filter='blur(7px) brightness(.95) contrast(1.35)';LG.drawImage(main,0,0,480,270);G.save();G.setTransform(1,0,0,1,0,0);G.globalCompositeOperation='screen';G.globalAlpha=o.bloom??.3;G.drawImage(lo,0,0,SW,SH);G.globalCompositeOperation='source-over';const q=G.createRadialGradient(960,540,620,960,540,1180);q.addColorStop(0,'rgba(0,0,0,0)');q.addColorStop(1,`rgba(4,0,14,${o.vig??.6})`);G.globalAlpha=1;G.fillStyle=q;G.fillRect(0,0,SW,SH);G.restore()}
const pulse=(B,p=9)=>Math.exp(-(B%1)*p*BEAT), kick=(b,B,k=9)=>B<b?0:Math.exp(-(B-b)*BEAT*k);

const SHOTS=[
[0,8,async(B,n)=>{ // ONE PICKAXE
 const v=await game('one',n,m=>{const w=io((B-4.6)/2.6);return {x:mix(m.x,336,w*.6),y:mix(m.y,360,w),z:mix(4.1-.9*io(B/4),1.18,w)+.02*Math.sin(B),r:mix(-.05,0,w)}});
 const land=v.m.land;{const [x,y]=v.pt(v.m.x,v.m.y);glow(x,y,150*v.s*.35,'#ffd98a',land?0:.3)}slam('YOU GET',.35,3.2,B,960,180,104,{});slam('1 PICKAXE',1,3.2,B,960,320,170,{c:'y'});
 slam('WOW.',4.75,5.85,B,960,880,170,{c:'w',spin:0});
 slam('NOW WATCH THIS',5.9,8,B,960,300,150,{c:'o'});const r=io((B-6)/2);if(r>0){G.globalAlpha=1;flash(r*.45,'#0a0418')}slam('NOW WATCH THIS',5.9,8,B,960+(hash(n)-.5)*22*r,300+(hash(n+9)-.5)*22*r,150,{c:'o'});
 if(B>7.72)flash((B-7.72)/.28);if(n<14)flash(1-n/14,'#000')}],
[8,16,async(B,n)=>{ // IT RAINS
 const w=io((B-11.6)/.6),w2=io((B-13.8)/.4);await game('rain',n,()=>({x:336+Math.sin(B*.7)*20*(1-w),y:mix(mix(300,330,w),598,w2),z:(mix(1.12,1.95,w)+w2*.35)*(1+.045*pulse(B)),r:mix(.02*Math.sin(B*1.3),-.045,w)+w2*.09}));
 const t=(B-8)*BEAT;lens(t+3,B<12?9:4,1,1);
 if(B<12){const s=t,k=s<.14?mix(3.2,.95,in3(s/.14)):.95+.05*back((s-.14)/.2),e=in3((B-11.55)/.45);flash(.25*(1-e),'#0a0424');rays(960,470,'#ffcf5a',.35*(1-e),t*.4);G.save();G.translate(960,540);const q=(k+.03*pulse(B))*(1+e*3.2);G.scale(q,q);G.rotate(s<.14?-.12*(1-s/.14):0);G.globalAlpha=(1-e)*cl(s/.05);G.drawImage(im.raintext,-960,-370,1920,1080);G.restore();ring(960,470,1900*out3(t/.7),90*(1-t/.7),'#fff2c0',.8*(1-t/.7));burst(960,420,t-.1,70,{v:2600,z:30,life:1.3})}
 slam('SMASH ROCKS',12,13.85,B,960,210,170,{c:'c',dx:-1});slam('STACK COINS',14,16,B,960,210,170,{c:'y'});
 flash(.95*kick(8,B,7));zoomBlur(kick(8,B,6)+.7*kick(12,B,9));whip(w2>0&&w2<1?.0:0);if(B>15.8)flash((B-15.8)*2)}],
[16,20,async(B,n)=>{ // THE MENUS
 const w=io((B-17.6)/.5),v=await game('shop',n,m=>({x:mix(336,-40,w)-0,y:mix(370,330,w),z:mix(1,1.62,w)*(1+.02*pulse(B)),par:.4,r:mix(0,-.03,w)}));
 slam('UPGRADE',16,20,B,mix(960,1440,w),mix(880,330,w),mix(150,120,w),{c:'g',dx:1});slam('EVERYTHING',17,20,B,mix(960,1440,w),mix(1000,460,w),mix(120,96,w),{c:'w',dx:1});
 flash(.6*kick(16,B,9));zoomBlur(.6*kick(16,B,9)+.5*in3((B-19.6)/.4),1.2)}],
[20,28,async(B,n)=>{ // WOOD TO INFINITY
 const b=B-20,i=Math.min(6,Math.floor(b)),q=i==6?(b-6):b-i,t=q*BEAT,C=['#c89a6a','#cfe0ff','#ffc02e','#5fe8ff','#b07aff','#ff5a3a','#ff8aff'][i];
 await game('picks',i*28+Math.min(56,t*60),()=>({x:336,y:360,z:1.5+t*.25,r:(i%2?-1:1)*.05,filter:'blur(5px) brightness(.62)'}));
 rays(960,560,C,.55,(i%2?-1:1)*(t*.8+i));glow(960,560,820,C,.6);const inn=out3(t/.13),X=960+(1-inn)*(i%2?-1300:1300),sz=(i==6?900:620+i*34)*(1+.05*Math.exp(-t*12));
 if(t<.13)for(let j=3;j>0;j--)pic('H'+PK[i],X+(i%2?-1:1)*j*110,560,sz,{a:.22,rot:-20});pic('H'+PK[i],X,545+Math.sin(t*4)*10,sz,{rot:mix(i%2?-70:70,i==6?t*10-8:-4+t*14,out3(t/.22)),filter:`drop-shadow(0 0 26px ${C})`});
 burst(960,560,t-.06,i==6?70:26,{s:i*50,v:i==6?2600:1700,z:20+i*2,c:[C,'#fff',C]});ring(960,560,1300*out3(t/.4),40*(1-t/.4),C,.7*(1-t/.4));
 const NM=['WOOD','IRON','GOLD','DIAMOND','COSMIC','DRAGON','INFINITY'][i],k=t<.1?mix(1.8,1,in3(t/.1)):1;cap(NM,960,930,i==6?210:150,{k,rainbow:i==6?t*.8:null,c:['o','w','y','c','p','r'][i],flash:cl(1-t/.12)});
 flash((i==6?.8:.16)*Math.exp(-t*14));zoomBlur((i==6?1:.5)*Math.exp(-t*12));if(B>27.75)flash((B-27.75)*3)}],
[28,36,async(B,n)=>{ // WORLDS
 const b=B-28,i=b<4?Math.floor(b):4+Math.floor((b-4)*2),q=b<4?b-i:((b-4)*2-(i-4))/2,t=q*BEAT,f=(i<4?i*29:116+(i-4)*15)+Math.min(i<4?28:14,t*60);let zn=0;
 await game('worlds',f,m=>(zn=m.zone,{x:336,y:300,z:(i<4?1.3:1.36)+t*.16,r:(i%2?-1:1)*(.045-.05*t),par:.9,sx:(i%2?1:-1)*(1-out3(t/.12))*300}));
 const NM={9:'PIXEL KINGDOM',16:'CANDY CAVERNS',4:'BRRR-ZONE',8:'MUSHROOM MADNESS',3:'BLOCKLANDS',15:'ORBIT STATION',6:'BACKROOMS',14:'COSMIC DISCO',18:'SKY OBBY',13:'THE VOID-O',17:'ROBOT FACTORY',20:'GLITCH ZONE'}[zn]||'';
 cap(NM,960,945,NM.length>13?118:140,{k:t<.09?mix(1.7,1,in3(t/.09)):1,c:['y','p','c','g'][i%4],flash:cl(1-t/.1)});
 if(b<7.9)cap('21 WORLDS',960,130,i<4?120:150,{k:(1+.07*pulse(i<4?B:B*2))*(b<.3?back(b/.3):1),rot:-3});
 flash((i<4?.2:.06)*Math.exp(-t*16));zoomBlur((i<4?.6:.4)*Math.exp(-t*16),1.14)}],
[36,46,async(B,n)=>{ // THE BOSS
 const b=B-36;if(b<2.5){const t=b*BEAT,f=Math.floor(t*11)%16,r=io(b/2.2);G.setTransform(1,0,0,1,0,0);G.fillStyle='#080206';G.fillRect(0,0,SW,SH);if(im.bossback.width){G.save();G.globalAlpha=.25+.5*r*(hash(Math.floor(n/4))>.25?1:.4);G.filter='blur(6px)';G.drawImage(im.bossback,-60-t*30,-40,2040,1148);G.restore()}
   glow(960,900,1000,'#ff5a1a',.35+.4*r);const sh=(hash(n)-.5)*18*r,big=mix(820,1330,in3(b/2.5));pic('B'+f,960+sh,mix(1010,600,out3(b/1.6)),big,{filter:`brightness(${mix(.12,1.08,io((b-.5)/1.2))})`});for(let i=0;i<40;i++){const u=(t*.5+hash(i))%1;glow(hash(i*3)*1920+Math.sin(u*6+i)*40,1100-u*1200,9+hash(i)*12,'#ff9a3a',1-u)}
   const w=(Math.floor(b*4)%2==0);G.fillStyle='rgba(240,20,40,.9)';for(const y of [0,1010])G.fillRect(0,y,1920,70);G.save();G.beginPath();G.rect(0,0,1920,70);G.rect(0,1010,1920,70);G.clip();G.fillStyle='#160206';for(let i=-2;i<34;i++){G.beginPath();const x=i*70+(t*160)%70;G.moveTo(x,0);G.lineTo(x+35,0);G.lineTo(x+5,70);G.lineTo(x-30,70);G.moveTo(x,1010);G.lineTo(x+35,1010);G.lineTo(x+5,1080);G.lineTo(x-30,1080);G.fill()}G.restore();
   slam('BOSS!',.5+36,38.5,B,960,300,300,{c:'r'});flash(.8*kick(36.5,B,9));flash(b<.12?1:0,'#000');zoomBlur(kick(36.5,B,8));finish.o={bloom:.45,vig:.85};return}
 const f=(b-2.5)*BEAT*60;let X=0;const v=await game('boss',f,m=>{X=m.dead;const p=io((b-6.9)/.5);return {x:336+(hash(n)-.5)*6,y:mix(300,320,p),z:mix(2.35+.15*Math.sin(B*1.6),1.35,p)*(1+.05*pulse(B)),r:.05*Math.sin(B*.9)*(1-p),par:.5}});
 const T=141/60/BEAT+2.5,d=(b-T)*BEAT;lens(b*BEAT,X?0:3,3,1);
 slam('THEY FIGHT BACK',39,41.2,B,960,975,130,{c:'o',dx:-1});slam('HIT HARDER',41.5,43.3,B,960,975,150,{c:'y',dx:1});
 if(d>=0){const [x,y]=v.pt(336,270);rays(x,y,'#ffb52e',.8*(1-d/1.2),d,16);ring(x,y,1700*out3(d/.8),140*(1-d/.8),'#ffe0a0',1-d/.8);ring(x,y,1200*out3((d-.08)/.8),70*(1-d/.8),'#ff5ac8',1-d/.8);burst(x,y,d,110,{v:3000,z:34,life:1.5});cap('BOSS DOWN!',960,520,220,{c:'y',k:d<.12?mix(2.6,1,in3(d/.12)):1+.03*Math.sin(d*9),rot:-4,flash:cl(1-d/.25)});slam('20 MORE TO GO',44.5,46.2,B,960,760,110,{c:'w'});flash(1.0*Math.exp(-d*8));zoomBlur(Math.exp(-d*5),1.25)}
 flash(.7*kick(38.5,B,9),'#ffd9a0')}],
[46,54,async(B,n)=>{ // PETS
 const b=B-46,t=b*BEAT,L=[['basic','duckling','#ffd23c',420],['gem','neondragon','#ff5af0',960],['magma','cosmicwhale','#6ab8ff',1500]];
 await game('worlds',45,()=>({x:336,y:360,z:1.25,par:.9,filter:'blur(9px) brightness(.5) saturate(1.2)'}));
 if(b<5){const cr=(b-3)*BEAT;for(const [i,[e,p,c,x]] of L.entries()){const q=b-i*.5;if(q<0)continue;const drop=out3(q/.35),y=mix(-400,600,drop)-(q<.9?Math.abs(Math.sin(cl((q-.35)/.5)*PI))*60:0),sh=b>1.5&&b<3?Math.sin(t*42+i)*(6+12*(b-1.5)):0;
   if(cr<0){glow(x,620,300+80*(b/3),c,.25+.5*cl((b-1)/2));pic('Eg'+e,x,y,470,{rot:sh,sy:q<.5&&q>.3?.86:1+.04*Math.sin(t*20)*(b>1.5)});if(b>2){G.save();G.globalAlpha=cl((b-2)*1.2);glow(x,600,200,'#fff',.7*(b-2));G.restore()}}
   else{const u=cr-i*.05,k=back(u/.3);rays(x,560,c,.75,u*1.4+i,10,760);glow(x,560,460,c,.7);pic('P'+p+(Math.floor(u*13)%8),x,560-Math.abs(Math.sin(u*7))*46,i==1?620:520,{k,rot:(1-out3(u/.35))*-200});burst(x,560,u,40,{s:i*90,v:1700,c:[c,'#fff','#ffd23c'],z:22});ring(x,560,620*out3(u/.5),60*(1-u/.5),c,1-u/.5)}}
  slam('HATCH PETS',46.5,49,B,960,170,170,{c:'p'});slam('AWWW!',49,51,B,960,170,190,{c:'y'});flash(.85*kick(49,B,8));zoomBlur(kick(49,B,8))}
 else{const u=(b-5)*BEAT;rays(960,540,'#ff8af0',.4,u);PET.forEach((p,i)=>{const x=-260+((u*760+i*340)%2400),h=Math.abs(Math.sin(u*9+i*.9));glow(x,730,260,['#ffd23c','#ff5af0','#6ab8ff','#ff8a3a','#a8f0ff','#7affc0','#ffcf3c'][i],.5);pic('P'+p+(Math.floor(u*13+i)%8),x,690-h*110,450,{rot:Math.sin(u*9+i)*7,sy:1-.1*(h<.15),fx:1})});slam('44 PETS.',51,54,B,960,210,170,{c:'c'});slam('ALL WEIRD.',52,54,B,960,360,120,{c:'w'});flash(.5*kick(51,B,9));whip(kick(51,B,7))}}],
[54,58,async(B,n)=>{ // MORE MORE MORE
 const b=B-54,i=b<1?0:b<2?1:2,q=b-i,t=q*BEAT;await game('crazy',i*29+t*60,()=>({x:336,y:350,z:[1.25,1.5,1.12][i]*(1+.06*pulse(B*2))+(i==2?in3((b-2)/2)*1.6:0),r:[.06,-.07,0][i]+(i==2?in3((b-2)/2)*.35:0),par:.6}));lens(b*BEAT+1,8,5,1);
 cap(['MORE!','MORE!!','MORE!!!'][i],960,540,[200,280,380][i]*(1+(i==2?.35*in3((b-2)/2):0)),{k:t<.1?mix(2.2,1,in3(t/.1)):1+.05*pulse(B*2),rot:[-6,5,-3][i]+(hash(n)-.5)*3,c:['y','o','w'][i],rainbow:i==2?t*1.5:null,flash:cl(1-t/.15)});
 flash(.25*Math.exp(-t*14));zoomBlur(.7*Math.exp(-t*12)+.8*in3((b-3)/1),1.25);if(b>3.7)flash((b-3.7)/.3)}],
[58,64,async(B,n)=>{ // END CARD
 const b=B-58,t=b*BEAT;G.setTransform(1,0,0,1,0,0);const L=(k,z,x,y)=>{const I=im[k];G.save();G.translate(960+x,540+y);G.scale(z,z);G.drawImage(I,-960,-540,1920,1080);G.restore()},s=Math.sin(t*.7);
 G.fillStyle='#0a0620';G.fillRect(0,0,SW,SH);L('rainback',1.12+t*.02,s*-14,0);rays(960,480,'#8ac8ff',.3,t*.15);G.save();G.filter='blur(1px)';lens(t+.6,8,2,1,true);G.restore();L('rainmid',1.05+t*.035,s*18,14);
 const k=t<.14?mix(3,.95,in3(t/.14)):.95+.05*back((t-.14)/.25);L('raintext',k*(1+.018*pulse(B,6)),0,-6);ring(960,400,1900*out3(t/.8),110*(1-t/.8),'#fff2c0',1-t/.8);burst(960,400,t-.1,90,{v:2900,z:30,life:1.6});
 if(b>1.5){const u=(b-1.5)*BEAT,z=back(u/.25)*(1+.035*Math.sin(t*7)),w=760,h=150;G.save();G.translate(960,930);G.scale(z,z);G.shadowColor='rgba(0,0,0,.6)';G.shadowBlur=30;G.shadowOffsetY=12;G.fillStyle='#0c3a12';G.beginPath();G.roundRect(-w/2,-h/2+14,w,h,36);G.fill();G.shadowColor='transparent';const q=G.createLinearGradient(0,-h/2,0,h/2);q.addColorStop(0,'#8dff5a');q.addColorStop(1,'#18a838');G.fillStyle=q;G.beginPath();G.roundRect(-w/2,-h/2,w,h,36);G.fill();G.lineWidth=7;G.strokeStyle='#eaffd8';G.stroke();const sx=((t*.8)%1.4-.2)*w-w/2;G.save();G.clip();G.fillStyle='rgba(255,255,255,.35)';G.beginPath();G.moveTo(sx,-h);G.lineTo(sx+70,-h);G.lineTo(sx-10,h);G.lineTo(sx-80,h);G.fill();G.restore();G.restore();cap('PLAY FREE',960,930,100,{k:z})}
 flash(kick(58,B,5));zoomBlur(kick(58,B,6));if(t>2.55)flash((t-2.55)/.25,'#000')}]];
async function frame(n){const B=n/60/BEAT;G.setTransform(1,0,0,1,0,0);G.globalAlpha=1;G.globalCompositeOperation='source-over';G.filter='none';finish.o=null;const s=SHOTS.find(s=>B>=s[0]&&B<s[1])||SHOTS[SHOTS.length-1];await s[2](B,n-Math.round(s[0]*BEAT*60));finish(finish.o||{});return main}
