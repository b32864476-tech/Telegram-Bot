// node tests/shot.js <ui.json> <outdir> : lays the dumped Roblox UI out with Roblox rules and takes screenshots; also reports text that does not fit
const fs=require('fs'),path=require('path'),{chromium}=require('playwright');const root=path.resolve(__dirname,'../..');
const D=JSON.parse(fs.readFileSync(process.argv[2]),(k,v)=>k=="k"&&!Array.isArray(v)?[]:v),out=process.argv[3];fs.mkdirSync(out,{recursive:true});
const b64=(f,m)=>`data:${m};base64,`+fs.readFileSync(f).toString('base64');const have=new Set(fs.readdirSync(root+'/out/icons').map(f=>f.slice(0,-4)));const used={};
const bg=fs.existsSync(root+'/out/map/hub.jpg')?b64(root+'/out/map/hub.jpg','image/jpeg'):'';
const page=`<html><head><style>@font-face{font-family:F;src:url(${b64(root+'/gen/fonts/FredokaOne-Regular.ttf','font/ttf')})}*{box-sizing:border-box;margin:0}body{width:1600px;height:900px;overflow:hidden;position:relative;font-family:F}div{position:absolute}.t{display:flex;white-space:pre;line-height:1.05;paint-order:stroke fill;-webkit-text-stroke-linejoin:round}</style></head><body></body></html>`;
function run([tree,icons,bg,dim]){
  document.body.innerHTML='';if(bg){document.body.style.background=`url(${bg}) center/cover`}
  const cv=document.createElement('canvas').getContext('2d'),W=1600,H=900,bad=[];const col=(c,a=0)=>c?`rgba(${c},${1-a})`:'none';const tw=(t,s)=>{cv.font=s+'px F';return Math.max(...String(t).split('\n').map(x=>cv.measureText(x).width))};
  const ud=(u,w,h)=>[u[0]*w+u[1],u[2]*h+u[3]];
  function size(n,w,h){let s=n._cell||ud(n.Size||[0,0,0,0],w,h);s=[...s];if((n.AutomaticSize||'')=='X'&&n.Text!==undefined)s[0]=Math.max(s[0],tw(n.Text,n.TextSize)+2);return s}
  function draw(n,x,y,w,h,host,trail){
    if(n.Visible===false)return;const e=document.createElement('div');e.style.cssText=`left:${x}px;top:${y}px;width:${w}px;height:${h}px;z-index:${n.ZIndex||1};`;
    if(n.BackgroundTransparency<1)e.style.background=col(n.BackgroundColor3,n.BackgroundTransparency);if(n.Rotation)e.style.transform=`rotate(${n.Rotation}deg)`;if(n.ClipsDescendants)e.style.overflow='hidden';e.style.isolation='isolate';host.appendChild(e);
    let pad=[0,0,0,0],lay=null,st=null;for(const c of n.k){if(c.c=='UICorner')e.style.borderRadius=Math.min(c.CornerRadius[1]+c.CornerRadius[0]*Math.min(w,h),Math.min(w,h)/2)+'px';if(c.c=='UIStroke'){if(c.ApplyStrokeMode=='Border')e.style.boxShadow=`0 0 0 ${c.Thickness}px ${col(c.Color)}`;else st=c}if(c.c=='UIPadding')pad=[c.PaddingLeft[1],c.PaddingTop[1],c.PaddingRight[1],c.PaddingBottom[1]];if(c.c=='UIListLayout'||c.c=='UIGridLayout')lay=c}
    if(n.icon){const i=document.createElement('div');i.style.cssText='inset:0;background:center/contain no-repeat url('+(icons[n.icon]||icons._)+')';if(n.ImageColor3&&n.ImageColor3[0]<60)i.style.filter='brightness(.09)';e.appendChild(i)}
    const txt=n.Text||(n.c=='TextBox'?n.PlaceholderText:'');
    if(txt){const t=document.createElement('div');t.className='t';const wr=n.TextWrapped;t.style.cssText=`inset:0;font-size:${n.TextSize}px;color:${col(n.TextColor3)};justify-content:${{Left:'flex-start',Right:'flex-end'}[n.TextXAlignment]||'center'};align-items:${{Top:'flex-start',Bottom:'flex-end'}[n.TextYAlignment]||'center'};text-align:${(n.TextXAlignment||'center').toLowerCase()};${wr?'white-space:normal;':''}${st?`-webkit-text-stroke:${st.Thickness*2}px ${col(st.Color)};`:''}`;const q=document.createElement('span');q.textContent=txt;t.appendChild(q);e.appendChild(t);
      const m=tw(txt,n.TextSize);if(!wr&&m>w+1&&w>0)bad.push(`${trail}: "${txt}" ${Math.round(m)}>${Math.round(w)}`);if(wr&&q.getBoundingClientRect().height>h+2)bad.push(`${trail}: wrapped "${txt}" too high`)}
    const iw=w-pad[0]-pad[2],ih=h-pad[1]-pad[3];let K=n.k.filter(c=>c.Size&&c.Position&&c.Visible!==false);const go=(c,cx,cy,cw,ch)=>draw(c,cx,cy,cw,ch,e,trail+'/'+c.n);
    if(!lay){for(const c of K){const s=size(c,iw,ih),p=ud(c.Position,iw,ih),a=c.AnchorPoint||[0,0];go(c,pad[0]+p[0]-a[0]*s[0],pad[1]+p[1]-a[1]*s[1],...s)}return}
    K=K.map((c,i)=>[c,i]).sort((a,b)=>(a[0].LayoutOrder-b[0].LayoutOrder)||a[1]-b[1]).map(q=>q[0]);
    if(lay.c=='UIGridLayout'){const s=ud(lay.CellSize,iw,ih),g=ud(lay.CellPadding,iw,ih),N=Math.max(1,Math.floor((iw+g[0])/(s[0]+g[0])));K.forEach((c,i)=>go(c,pad[0]+i%N*(s[0]+g[0]),pad[1]+Math.floor(i/N)*(s[1]+g[1]),...s));if(n.c!='ScrollingFrame'&&Math.ceil(K.length/N)*(s[1]+g[1])-g[1]>ih+1)bad.push(trail+': grid overflows');return}
    const hz=lay.FillDirection=='Horizontal',S=K.map(c=>size(c,iw,ih)),g=lay.Padding[1],T=S.reduce((a,s)=>a+s[hz?0:1],0)+g*Math.max(0,K.length-1),al=v=>({Center:.5,Right:1,Bottom:1}[v]||0),ax=al(lay.HorizontalAlignment),ay=al(lay.VerticalAlignment);if(n.c!='ScrollingFrame'&&T>(hz?iw:ih)+1)bad.push(trail+': list overflows '+T+'>'+(hz?iw:ih));let p=((hz?iw:ih)-T)*(hz?ax:ay);
    K.forEach((c,i)=>{const s=S[i];hz?go(c,pad[0]+p,pad[1]+(ih-s[1])*ay,...s):go(c,pad[0]+(iw-s[0])*ax,pad[1]+p,...s);p+=s[hz?0:1]+g})}
  for(const t of tree){if(t=='dim'){const d=document.createElement('div');d.style.cssText='inset:0;background:rgba(5,6,14,.45)';document.body.appendChild(d);continue}const s=size(t,W,H),p=ud(t.Position||[0,0,0,0],W,H),a=t.AnchorPoint||[0,0];const h=document.createElement('div');h.style.cssText='inset:0;isolation:isolate';document.body.appendChild(h);draw(t,p[0]-a[0]*s[0],p[1]-a[1]*s[1],...s,h,t.n)}
  return bad}
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:1600,height:900}});await p.setContent(page);await p.evaluate(()=>document.fonts.load('20px F'));
 const names=t=>t.icon?[t.icon,...t.k.flatMap(names)]:t.k.flatMap(names);let miss=new Set();
 const blank='data:image/svg+xml;base64,'+Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"><circle cx="5" cy="5" r="3.4" fill="#141826"/><text x="5" y="6.6" font-size="4.6" text-anchor="middle" fill="#5a6687">?</text></svg>').toString('base64');
 for(const k of Object.keys(D).sort()){const tree=k=='hud'?[D.hud]:[D.hud,'dim',D[k]];const ic={_:blank};for(const n of tree.flatMap(t=>t=='dim'?[]:names(t)))if(have.has(n))ic[n]=used[n]??=b64(root+'/out/icons/'+n+'.png','image/png');else miss.add(n);
  const bad=await p.evaluate(run,[tree,ic,bg]);await p.waitForTimeout(60);await p.screenshot({path:`${out}/${k}.png`});bad.length&&console.log(k,bad.slice(0,8).join('\n   '))}
 console.log('icons missing:',[...miss].length,[...miss].slice(0,12).join(' '));await b.close()})();
