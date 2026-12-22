// Flat 2D icons for the UI: vector shapes, one shade tone, one thick outline.
// NODE_PATH=$(npm root -g) node gen/icons2d.js  -> out/icons/<name>.png (256 px), out/icons_atlas.png (6x5 cells of 170 px, below them small copies of 68 px for buttons)
const fs=require('fs'),path=require('path'),{chromium}=require('playwright');const root=path.resolve(__dirname,'..');
const INK='#12141f',Go='#ffc527',GoD='#f0980f',Wh='#ffffff',Rd='#ff4358',Bl='#38a4ff',Gn='#42cf57',Pk='#ff5ba3',Pu='#9a57ff',St='#d3dcee',Br='#a85a2a',BrD='#7c3d18';
const S=a=>Math.sin(a*Math.PI/180),C=a=>Math.cos(a*Math.PI/180),f=x=>x.toFixed(2);
const el=(t,a)=>`<${t} ${a}/>`,p=d=>el('path',`d="${d}"`),c=(x,y,r)=>el('circle',`cx="${x}" cy="${y}" r="${r}"`),e=(x,y,rx,ry,a=0)=>el('ellipse',`cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" transform="rotate(${a} ${x} ${y})"`),r=(x,y,w,h,q=4,a=0)=>el('rect',`x="${x}" y="${y}" width="${w}" height="${h}" rx="${q}" transform="rotate(${a} ${x+w/2} ${y+h/2})"`);
const poly=a=>p('M'+a.map(q=>f(q[0])+' '+f(q[1])).join('L')+'Z'),star=(x,y,R,k,a=0)=>poly([...Array(10)].map((_,i)=>[x+(i%2?k:R)*S(36*i+a),y-(i%2?k:R)*C(36*i+a)]));
const line=(d,w)=>el('path',`d="${d}" data-w="${w}"`);
// part: [shape, colour, kind]  kind: '' outlined + shaded, 'i' lies inside (thin line), 'n' no line at all, 'f' outlined but no shade
const heart=p('M50 88C20 66 9 52 9 34C9 20 19 11 31 11C40 11 46 16 50 23C54 16 60 11 69 11C81 11 91 20 91 34C91 52 80 66 50 88Z');
const potion=(a,b)=>[[r(38,17,24,28,3),'#e8f1ff',''],[r(33,26,34,10,5),Go,''],[r(40,6,20,17,4),Br,''],[c(50,62,31),'#e8f1ff',''],[p('M22 60C32 53 41 66 52 60C63 54 70 60 78 58A28 28 0 1 1 22 60Z'),a,'n'],[c(42,74,4),b,'n'],[c(56,80,3),b,'n'],[c(60,69,2.6),b,'n'],[e(33,51,4.5,8.5,32),Wh,'n']];
const gem=(x,y,k)=>{const q=(...a)=>poly(a.map(([u,v])=>[x+u*k,y+v*k]));return[[q([-26,-24],[26,-24],[42,-4],[0,38],[-42,-4]),'#29b6ff','f'],[q([-26,-24],[-12,-4],[-42,-4]),'#7fe0ff','n'],[q([-26,-24],[0,-24],[-12,-4]),'#c4f3ff','n'],[q([0,-24],[12,-4],[-12,-4]),'#6bd6ff','n'],[q([0,-24],[26,-24],[12,-4]),'#8fe6ff','n'],[q([26,-24],[42,-4],[12,-4]),'#3fbcff','n'],[q([-42,-4],[-12,-4],[0,38]),'#2aa6f5','n'],[q([-12,-4],[12,-4],[0,38]),'#49c4ff','n'],[q([12,-4],[42,-4],[0,38]),'#1583d8','n']]};
const chest=(a,b,n)=>[[p('M10 46C10 26 20 16 32 16H68C80 16 90 26 90 46Z'),b,''],[r(10,44,80,40,6),a,''],[p('M22 84V44C22 28 25 20 30 16H40C36 21 34 30 34 44V84Z'),Go,'i'],[p('M78 84V44C78 28 75 20 70 16H60C64 21 66 30 66 44V84Z'),Go,'i'],[r(8,41,84,9,4),n,''],[r(40,36,20,24,5),'#ffe06a',''],[c(50,45,4),INK,'n'],[r(48.2,46,3.6,9,1.5),INK,'n']];
const cart=[[line('M8 18H20L27 34','7'),St,''],[c(44,26,14),Pk,''],[c(66,27,13),Gn,''],[p('M20 32H92L83 64H29Z'),Go,''],[r(38,39,6,18,3,-6),Wh,'n'],[r(53,39,6,18,3),Wh,'n'],[r(68,39,6,18,3,6),Wh,'n'],[r(30,66,52,8,4),St,''],[c(38,83,9),'#3a4260',''],[c(74,83,9),'#3a4260',''],[c(38,83,3.4),St,'n'],[c(74,83,3.4),St,'n']];
const I={
Heart:[[heart,'#ff3f6c',''],[e(28,29,6.5,10,38),'#ffc4d3','n']],
Coin:[[c(50,50,41),GoD,''],[c(50,50,32),'#ffd84a','i'],[star(50,51,21,10),GoD,'n'],[p('M24 44A27 27 0 0 1 42 25'),'','h']],
Rebirth:[[star(50,54,46,23),Pu,''],[star(50,54,24,12),'#e9d6ff','n']],
Gem:gem(50,46,1.02),
GemPile:[...gem(50,27,.56),...gem(26,59,.56),...gem(74,59,.56),...gem(50,72,.6)],
GemChest:[...chest('#6a35ff','#8656ff','#5fe6ff'),...gem(20,80,.38),...gem(80,80,.38)],
Chest:chest('#b3592a','#cf7238',Go),
Backpack:[[line('M39 20C39 8 61 8 61 20','7'),'#2467c9',''],[r(7,50,18,32,8),'#2f7fe6',''],[r(75,50,18,32,8),'#2f7fe6',''],[r(17,17,66,72,20),'#46a0ff',''],[p('M17 40C17 24 26 17 37 17H63C74 17 83 24 83 40V44C83 49 79 51 75 51H25C21 51 17 49 17 44Z'),'#6cb8ff','i'],[r(27,60,46,23,8),'#6cb8ff','i'],[r(43,43,14,17,4),Go,'i']],
Bolt:[[poly([[62,5],[18,56],[45,56],[34,95],[84,40],[55,40]]),'#ffce2e','']],
Book:[[r(20,10,66,80,7),'#1aa796',''],[r(26,76,58,11,3),Wh,'i'],[r(16,8,66,72,7),'#25d1bb',''],[r(16,8,13,72,6),'#159a8a','n'],[star(56,38,18,8.5),Go,'i'],[r(43,63,26,6,3),Go,'n']],
Boot:[[p('M36 28C24 34 14 30 5 15C3 30 6 38 14 42C8 43 7 45 6 45C10 53 17 56 24 55C22 57 21 59 20 60C27 65 33 63 38 58Z'),Wh,''],[p('M34 18H66V48C78 50 93 55 93 72V78H34Z'),'#38a4ff',''],[r(30,10,40,14,6),Wh,''],[r(30,76,66,13,6),Wh,''],[r(68,58,15,6,3,14),'#a9d9ff','n']],
Cart:cart,Shop:cart,
Clock:[[c(50,50,41),Go,''],[c(50,50,31),Wh,'i'],...[0,90,180,270].map(a=>[c(50+24*S(a),50+24*C(a),2.6),'#9aa6c0','n']),[line('M50 50V30','6'),INK,'n'],[line('M50 50L63 58','6'),INK,'n'],[c(50,50,5),Rd,'n']],
Clover:[[line('M52 52C54 72 60 82 70 91','8'),'#2ea645',''],...[45,135,225,315].map(a=>{const x=50+21*S(a),y=47-21*C(a);return[`<g transform="translate(${f(x)} ${f(y)}) rotate(${a}) scale(.46) translate(-50 -53)">${heart}</g>`,Gn,'']}),...[315].map(a=>[e(27,22,4,7,45),'#b9f5c0','n']),[c(50,47,5),'#b9f5c0','n']],
Crown:[[poly([[14,74],[7,30],[30,48],[50,16],[70,48],[93,30],[86,74]]),Go,''],[r(12,70,76,16,6),GoD,''],[c(8,27,7),Pk,''],[c(50,14,8),Pk,''],[c(92,27,7),Pk,''],[e(50,60,7,8),Rd,'n'],[c(30,64,4.6),Bl,'n'],[c(70,64,4.6),Bl,'n']],
Gear:[[p([...Array(8)].map((_,i)=>[[-13,31],[-8.5,43],[8.5,43],[13,31]].map(([t,R])=>`${i||t>-13?'L':'M'}${f(50+R*S(45*i+t*(R>40?1.05:1)))} ${f(50-R*C(45*i+t*(R>40?1.05:1)))}`).join('')).join('')+'Z'),'#d3dcee',''],[c(50,50,20),'#9fabc6','n'],[c(50,50,12),INK,'n']],
Gift:[[r(14,44,72,44,6),'#ff4d86',''],[r(8,28,84,20,6),'#ff76a4',''],[r(42,28,16,60,1),Go,'i'],[line('M50 27C44 8 24 6 24 17C24 26 40 27 50 27C60 27 76 26 76 17C76 6 56 8 50 27','8'),Go,''],[c(50,26,7),'#ffdc62','']],
Globe:[[r(24,84,50,11,5),GoD,''],[line(`M${f(48+37*S(22))} ${f(42-37*C(22))}A37 37 0 0 1 ${f(48-37*S(22))} ${f(42+37*C(22))}`,'7'),Go,''],[c(48,42,28),'#6fd4ff',''],
 [p('M24 30C28 21 37 15 46 15C49 20 45 24 41 26C38 28 41 33 37 36C33 39 28 37 24 30Z'),Gn,'n'],[p('M48 37C55 32 66 36 66 45C65 55 58 63 52 61C46 57 49 52 46 48C44 44 44 40 48 37Z'),Gn,'n'],[p('M58 17C66 20 72 26 74 32C68 34 61 28 58 17Z'),Gn,'n'],[p('M24 50C31 48 37 54 36 64C30 62 25 57 24 50Z'),Gn,'n'],[e(33,28,3.4,6,40),'#d9f5ff','n']],
Lock:[[line('M30 48V32C30 6 70 6 70 32V48','11'),St,''],[r(15,42,70,48,11),Go,''],[c(50,61,8),INK,'n'],[r(46.4,62,7.2,17,3.4),INK,'n'],[r(23,50,6,16,3),'#fff0b0','n']],
Magnet:[[p('M10 12H36V50C36 70 64 70 64 50V12H90V50C90 104 10 104 10 50Z'),Rd,''],[p('M10 12H36V32H10Z'),Wh,'i'],[p('M64 12H90V32H64Z'),Wh,'i'],[p('M18 44C17 60 22 71 31 77'),'','h']],
Paw:[[p('M30 34H70L66 52H34Z'),INK,'n'],[e(16,41,10,14,-22),'#ffb27d',''],[e(38,22,11,15,-6),'#ffb27d',''],[e(63,22,11,15,6),'#ffb27d',''],[e(85,41,10,14,22),'#ffb27d',''],[p('M50 43C66 43 80 62 80 75C80 90 66 90 50 86C34 90 20 90 20 75C20 62 34 43 50 43Z'),'#ffb27d',''],[e(35,17,3,5,-6),'#ffe0c9','n'],[e(60,17,3,5,6),'#ffe0c9','n'],[e(36,63,5,8,38),'#ffe0c9','n']],
PotionCoins:potion('#ffb91f','#ffe58c'),PotionDamage:potion('#ff4358','#ffa7b1'),PotionLuck:potion('#42cf57','#b9f5c0'),PotionSpeed:potion('#38a4ff','#b7deff'),
Sword:[[p('M86 6L94 14L90 36L48 76L26 54L66 10Z'),'#dfe7f6','f'],[p('M94 14L90 36L48 76L37 65Z'),'#aab7d2','n'],[line('M22 78L33 67','10'),Br,''],[line('M18 47L53 82','11'),Go,''],[c(17,83,9),GoD,'']],
Ticket:[[`<g transform="rotate(-12 50 50)"><path d="M6 24H94V40A10 10 0 0 0 94 60V76H6V60A10 10 0 0 0 6 40Z"/></g>`,'#ff4a66',''],[r(25,33,50,34,4,-12),'#fff2cf','n'],[star(50,51,14,6.6,-12),Go,'i']],
Trophy:[[line('M26 24H10C10 44 20 50 32 50','7'),GoD,''],[line('M74 24H90C90 44 80 50 68 50','7'),GoD,''],[r(43,58,14,20,2),GoD,''],[p('M22 12H78V32C78 54 66 64 50 64C34 64 22 54 22 32Z'),Go,''],[r(18,8,64,11,5),'#ffdc62',''],[star(50,38,14,6.6),Wh,'n'],[r(26,76,48,15,5),BrD,'']],
Wheel:(()=>{const K=[Rd,Bl,Go,Gn,Pu,'#ff8d2f',Pk,'#25d1bb'];return[[p('M34 78H66L74 95H26Z'),BrD,''],[c(50,49,39),GoD,''],...K.map((k,i)=>[p(`M50 49L${f(50+31*S(45*i))} ${f(49-31*C(45*i))}A31 31 0 0 1 ${f(50+31*S(45*i+45))} ${f(49-31*C(45*i+45))}Z`),k,'n']),[c(50,49,8),'#ffe06a','i'],[p('M40 5H60L50 25Z'),Wh,'']]})(),
};
module.exports={names:Object.keys(I)};
let uid=0;const esc=(s,a)=>s.replace(/<(path|circle|ellipse|rect)( [^>]*?)\/>/g,(m,t,b)=>{const w=/data-w="([\d.]+)"/.exec(b);return `<${t}${b} ${w?a.line(+w[1]):a.fill}/>`});
const mix=(h,k,t)=>'#'+[1,3,5].map((i,q)=>Math.round(parseInt(h.slice(i,i+2),16)*(1-t)+k[q]*t).toString(16).padStart(2,'0')).join('');
const shade=h=>{const v=[1,3,5].map(i=>parseInt(h.slice(i,i+2),16));return v[0]>220&&v[1]>150&&v[2]<130?mix(h,[226,96,0],.5):mix(h,[60,20,90],.26)};
function svg(P,px){let a='',b='',d='';const J='stroke-linejoin="round" stroke-linecap="round"';
 for(const[s,col,k]of P){if(k=='h'){b+=esc(s,{fill:`fill="none" stroke="#fff" stroke-opacity=".75" stroke-width="5" ${J}`});continue}
  if(k==''||k=='f')a+=esc(s,{fill:`fill="${INK}" stroke="${INK}" stroke-width="11" ${J}`,line:w=>`fill="none" stroke="${INK}" stroke-width="${w+11}" ${J}`});
  if(k!='n')b+=esc(s,{fill:`fill="${INK}" stroke="${INK}" stroke-width="${k=='i'?4.4:6}" ${J}`,line:w=>`fill="none" stroke="${INK}" stroke-width="${w+6}" ${J}`});
  const F=z=>esc(s,{fill:`fill="${z}"`,line:w=>`fill="none" stroke="${z}" stroke-width="${w}" ${J}`});
  if(k==''&&!s.includes('data-w')){const id='m'+uid++;d+=`<mask id="${id}">${F('#fff')}</mask>`;b+=F(shade(col))+`<g mask="url(#${id})"><g transform="translate(-3.4 -4.6)">${F(col)}</g></g>`}else b+=F(col)}
 return`<svg xmlns="http://www.w3.org/2000/svg" width="${px}" height="${px}" viewBox="-4 -4 108 108"><defs>${d}</defs>${a}${b}</svg>`}
if(require.main===module)(async()=>{const br=await chromium.launch(),pg=await br.newPage({viewport:{width:256,height:256}}),N=Object.keys(I).filter(n=>n!='Shop');
 // centre and scale every icon to the same box
 const fit=async(P)=>{await pg.setContent('<style>body{margin:0;background:transparent}</style>'+svg(P,256).replace('-4 -4 108 108','-22 -22 144 144'));const u=(await pg.screenshot({omitBackground:true})).toString('base64');return pg.evaluate(async u=>{const m=new Image();m.src='data:image/png;base64,'+u;await m.decode();const c=document.createElement('canvas');c.width=c.height=256;const g=c.getContext('2d');g.drawImage(m,0,0);const d=g.getImageData(0,0,256,256).data;let b=[256,256,0,0];for(let y=0;y<256;y++)for(let x=0;x<256;x++)if(d[(y*256+x)*4+3]>20)b=[Math.min(b[0],x),Math.min(b[1],y),Math.max(b[2],x+1),Math.max(b[3],y+1)];return b.map(v=>v*144/256-22)},u)};
 const out={};for(const n of N){const b=await fit(I[n]),k=Math.max(b[2]-b[0],b[3]-b[1])+2,x=(b[0]+b[2])/2-k/2,y=(b[1]+b[3])/2-k/2;out[n]=svg(I[n],0).replace('viewBox="-4 -4 108 108"',`viewBox="${f(x)} ${f(y)} ${f(k)} ${f(k)}"`)}
 for(const n of N){await pg.setContent('<style>body{margin:0;background:transparent}</style>'+out[n].replace('width="0" height="0"','width="256" height="256"'));await pg.screenshot({path:`${root}/out/icons/${n}.png`,omitBackground:true});if(n=='Cart')fs.copyFileSync(`${root}/out/icons/Cart.png`,`${root}/out/icons/Shop.png`)}
 await pg.setViewportSize({width:1024,height:1024});await pg.setContent('<style>body{margin:0;background:transparent}svg{position:absolute}</style>'+N.map((n,i)=>out[n].replace('width="0" height="0"',`width="166" height="166" style="left:${i%6*170+2}px;top:${Math.floor(i/6)*170+2}px"`)).join('')+N.map((n,i)=>out[n].replace(/m(\d+)/g,'s$1').replace('width="0" height="0"',`width="64" height="64" style="left:${i%15*68+2}px;top:${852+Math.floor(i/15)*68+2}px"`)).join(''));await pg.screenshot({path:root+'/out/icons_atlas.png',omitBackground:true});
 fs.writeFileSync(root+'/out/icons_atlas.json',JSON.stringify(N));await br.close()})();
