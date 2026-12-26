// Shared drawing kit. All scenes draw on a 1080x1920 canvas; k is time in beats.
const W=1080,H=1920,MID='#191923',IV='#F5F0E8',CO='#FF765F',VI='#A995DB',PL='#46509E',MA='#B0567F',OR='#FF9A66',DP='#2A2550',PU='#5B2A86',LV='#8A5BD6',NI='#262244';
const SK=['#8D5A3B','#E2B48C','#5C3A28','#C98F63'];
let g=null;const V=[];
const cl=(x,a=0,b=1)=>Math.max(a,Math.min(b,x)),mix=(a,b,u)=>a+(b-a)*u,ss=(a,b,x)=>{x=cl((x-a)/(b-a));return x*x*(3-2*x)},TAU=Math.PI*2,rad=d=>d*Math.PI/180;
const back=u=>{u=cl(u)-1;return 1+2.7*u*u*u+1.7*u*u};// overshoot ease-out
const keys=(x,p)=>{if(x<=p[0][0])return p[0][1];for(let i=1;i<p.length;i++)if(x<=p[i][0])return mix(p[i-1][1],p[i][1],ss(p[i-1][0],p[i][0],x));return p[p.length-1][1]};
const rng=s=>{const r=()=>(s=(s*16807)%2147483647)/2147483647;r();r();r();return r};
const range=(a,b,s=1)=>{const r=[];for(let x=a;x<b-1e-6;x+=s)r.push(+x.toFixed(4));return r};
const prev=(c,k)=>{let r=null;for(const x of c)if(x.b<=k+1e-6)r=x;return r},next=(c,k)=>c.find(x=>x.b>k+1e-6)||null;
const since=(c,k)=>{const p=prev(c,k);return p?k-p.b:99};
const hit=(c,k,d=5)=>Math.exp(-since(c,k)*d);
// bump that peaks exactly on each cue: rises a little before, falls after
const bump=(c,k,pre=.22,post=.45)=>{let m=0;for(const x of c){const d=k-x.b;if(d>-pre&&d<=0)m=Math.max(m,ss(-pre,0,d));else if(d>0&&d<post+(x.len||0))m=Math.max(m,d<(x.len||0)?1:1-ss(0,post,d-(x.len||0)))}return m};
const fill=c=>{g.fillStyle=c;g.fillRect(-W,-H,3*W,3*H)};
const P=s=>new Path2D(s);
const at=(x,y,s,r,f)=>{g.save();g.translate(x,y);if(r)g.rotate(r);if(Array.isArray(s))g.scale(s[0],s[1]);else g.scale(s,s);f();g.restore()};
const fs=(p,f,lw=9,st=MID)=>{g.lineJoin=g.lineCap='round';if(f){g.fillStyle=f;g.fill(p)}if(lw){g.lineWidth=lw;g.strokeStyle=st;g.stroke(p)}};
const circ=(x,y,r,f,lw=0,st=MID,ry)=>{const p=new Path2D();p.ellipse(x,y,Math.max(0,r),Math.max(0,ry??r),0,0,TAU);fs(p,f,lw,st)};
const box=(x,y,w,h,r,f,lw=0,st=MID)=>{const p=new Path2D();p.roundRect(x,y,w,h,r);fs(p,f,lw,st)};
const line=(pts,w,c)=>{g.lineJoin=g.lineCap='round';g.lineWidth=w;g.strokeStyle=c;g.beginPath();for(const p of pts)g.lineTo(...p);g.stroke()};
const limb=(pts,w,c,o=8)=>{line(pts,w+o*2,MID);line(pts,w,c)};
const ring=(x,y,r,c,w=9,a=1,ry)=>{g.save();g.globalAlpha=cl(a);circ(x,y,r,null,w,c,ry);g.restore()};
const burst=(x,y,d,c,r=130,n=10)=>{if(d<0||d>1)return;const e=1-Math.pow(1-d,3);ring(x,y,r*(.8+e),c,16*(1-e)+3,1-d);g.save();g.globalAlpha=1-d;for(let j=0;j<n;j++){const a=j/n*TAU+.3,q=r*(1+e*1.05),z=q+48*(1-e);line([[x+Math.cos(a)*q,y+Math.sin(a)*q],[x+Math.cos(a)*z,y+Math.sin(a)*z]],9,c)}g.restore()};
function txt(s,x,y,size,col,{max=900,pop=1,out=null,al='center',w=800}={}){g.save();g.font=`${w} ${size}px S`;g.letterSpacing=(-size*.025)+'px';const m=g.measureText(s).width;if(m>max){size*=max/m;g.font=`${w} ${size}px S`;g.letterSpacing=(-size*.025)+'px'}
 if(al=='center')pop=Math.min(pop,1050/g.measureText(s).width);// a popping headline stays on screen
 g.translate(x,y);g.scale(pop,pop);g.textAlign=al;g.lineJoin='round';if(out){g.strokeStyle=out;g.lineWidth=size*.17;g.strokeText(s,0,0)}g.fillStyle=col;g.fillText(s,0,0);g.restore()}
// headline captions: [from,to,'LINE|LINE',colour?]
function caps(k,list,col=MID,out=null){for(const[a,b,s,c]of list){if(k<a||k>=b)continue;const d=k-a,pop=a<=0?1:1+.25*Math.exp(-d*7)*Math.cos(d*10),L=s.split('|');
 if(L.length==1)txt(L[0],540,392,L[0].length>10?122:148,c||col,{pop,out});else L.forEach((q,i)=>txt(q,540,322+i*124,118,c||col,{pop,out}))}}
const hill=['#FF765F','#5B2A86','#FF9A66','#2A2550','#8A5BD6','#B0567F','#FF5A3C','#3A2468','#A995DB','#1F1D3D','#FF765F','#6A3FB5','#C9688A','#2A2550'],hh=[26,34,18,40,30,22,28,44,24,46,20,38,26,52];
// layered ribbons growing from line y (up: dir -1, down: +1). side = extra height at the edges
function waves(y,amt,k,{dir=-1,side=1,sp=.25,punch=0,n=14,ext=60}={}){let c=0;const top=hh.map(h=>c+=h);for(let i=n-1;i>=0;i--){g.beginPath();g.moveTo(-ext,y-dir*6);for(let x=-ext;x<=W+ext;x+=20){const u=(x-540)/540,q=i/14,b=top[i]*(.45+side*Math.min(1.25,u*u)),w=(Math.sin(u*2.6+k*sp+i*.32)*34+Math.sin(u*5.1-k*sp*1.7+i*.55)*15+Math.sin(u*9+k*sp*2.6+i*.9)*5)*(.25+q);g.lineTo(x,y+dir*Math.max(0,(b+w)*amt*(1+.08*punch)+3))}g.lineTo(W+ext,y-dir*6);g.closePath();g.fillStyle=hill[i];g.fill()}}
function ball(x,y,r,rot=0,sq=0){at(x,y,[1+sq,1-sq],0,()=>{circ(0,0,r,IV);g.save();g.beginPath();g.arc(0,0,r,0,TAU);g.clip();g.rotate(rot);const pent=(cx,cy,q,a0)=>{const p=new Path2D();for(let i=0;i<5;i++)p.lineTo(cx+Math.cos(a0+i*TAU/5)*q,cy+Math.sin(a0+i*TAU/5)*q);p.closePath();fs(p,MID,0)};pent(0,0,r*.36,0);for(let i=0;i<5;i++){const a=i*TAU/5;line([[Math.cos(a)*r*.3,Math.sin(a)*r*.3],[Math.cos(a)*r*.75,Math.sin(a)*r*.75]],r*.07,MID);pent(Math.cos(a)*r*.98,Math.sin(a)*r*.98,r*.36,a+Math.PI)}g.restore();circ(0,0,r,null,r*.09)})}
function orb(x,y,r,c=CO,sq=0){at(x,y,[1+sq,1-sq],0,()=>{circ(0,0,r,c,9);g.save();g.beginPath();g.arc(0,0,r-4,0,TAU);g.clip();circ(-r*.35,-r*.4,r*.3,'rgba(255,255,255,.55)');g.restore()})}
function heart(x,y,s,c,lw=9,st=MID){at(x,y,s,0,()=>fs(P('M0,78 C-120,0 -96,-92 -42,-88 C-14,-86 0,-62 0,-50 C0,-62 14,-86 42,-88 C96,-92 120,0 0,78Z'),c,lw,st))}
function arrow(x,y,s,r,c,lw=9){at(x,y,s,r,()=>fs(P('M-90,-26 L20,-26 L20,-74 L104,0 L20,74 L20,26 L-90,26Z'),c,lw))}// points right
// side-view shoe, toe to the right, ankle at (0,0), sole at y=74
function shoeSide(x,y,s,r=0,ac=CO,up=IV){at(x,y,s,r,()=>{fs(P('M-62,62 L150,62 C168,62 170,92 148,92 L-50,92 C-74,92 -78,66 -62,62Z'),ac);fs(P('M-52,-26 C-20,-14 14,-14 40,-30 C58,0 96,18 134,28 C160,36 162,64 146,64 L-60,64 C-74,34 -62,4 -52,-26Z'),up);fs(P('M-52,30 C-20,20 0,40 30,64 L-6,64 C-20,50 -36,50 -62,56Z'),ac,0);for(const i of[0,1,2])line([[46+i*22,-8+i*13],[30+i*22,14+i*11]],8,MID)})}
// top-view shoe pointing up
function shoeTop(x,y,s,m=1,ac=CO,r=0){at(x,y,[s*m,s],r,()=>{const o=P('M-8,-176 C30,-178 62,-140 66,-84 C69,-40 52,-6 50,40 C50,90 56,120 46,158 C36,190 -36,190 -46,158 C-56,120 -50,76 -56,30 C-62,-14 -76,-50 -72,-96 C-67,-146 -44,-174 -8,-176Z');fs(o,ac);const u=P('M-8,-158 C22,-160 47,-128 51,-82 C53,-40 38,-6 37,40 C37,86 42,116 34,146 C26,168 -26,168 -34,146 C-42,116 -36,76 -42,30 C-48,-14 -60,-50 -57,-94 C-52,-134 -36,-156 -8,-158Z');fs(u,IV,0);g.save();g.clip(u);fs(P('M-80,-180 L80,-180 L80,-116 C40,-84 -30,-84 -80,-112Z'),'#DDD5C9',0);fs(P('M80,-40 C40,-20 22,30 40,92 L80,92Z'),ac,0);fs(P('M-80,-30 C-40,-6 -30,40 -44,96 L-80,96Z'),ac,0);g.restore();fs(P('M-27,-84 C-10,-94 14,-94 26,-82 L22,44 L-26,44Z'),'#CFC6BA',0);for(let j=0;j<5;j++)line([[-29,-70+j*25],[26,-62+j*25]],10,MID);circ(0,104,39,MID,0,MID,52);circ(0,112,31,ac,0,MID,42)})}
// running figure. ph in cycles (one cycle = two steps); near foot lands at ph=0, far foot at .5
const TH=[[0,28],[.2,2],[.4,-28],[.55,-12],[.7,28],[.85,48],[1,28]],KN=[[0,14],[.2,28],[.4,22],[.55,85],[.7,100],[.85,60],[1,14]];
function legPts(ph,L,amp=1){ph=((ph%1)+1)%1;const a=rad(keys(ph,TH)*amp),b=a-rad(keys(ph,KN)*amp);const kx=Math.sin(a)*L,ky=Math.cos(a)*L;return[[0,0],[kx,ky],[kx+Math.sin(b)*L,ky+Math.cos(b)*L],b]}
function runner(x,y,s,ph,{skin=SK[0],shirt=CO,short=MID,shoe=VI,hair=MID,amp=1,phones=true,baton=false,arm=null,lean=.12,band=null}={}){at(x,y,s,0,()=>{const L=92,A=legPts(ph,L,amp),B=legPts(ph+.5,L,amp);const low=Math.max(A[2][1],B[2][1])+44,fl=Math.pow(Math.max(0,Math.sin((ph*2-.72)*TAU*.5*1)),1)*0+14*amp*ss(.7,.9,((ph*2)%1+1)%1)*(1-ss(.9,1,((ph*2)%1+1)%1));
 g.translate(0,-low-fl);const leg=(q)=>{limb([q[0],q[1],q[2]],34,skin);limb([q[0],[q[1][0]*.62,q[1][1]*.62]],46,short);shoeSide(q[2][0],q[2][1],.5,-q[3]*.75+rad(-4),shoe)};
 const up=[Math.sin(lean)*150,-Math.cos(lean)*150];const armp=(a,e)=>{const sx=up[0]*.86,sy=up[1]*.86,ex=sx+Math.sin(a)*66,ey=sy+Math.cos(a)*66;return[[sx,sy],[ex,ey],[ex+Math.sin(a+e)*62,ey+Math.cos(a+e)*62]]};
 const sw=q=>rad(-keys(((q%1)+1)%1,TH)*1.05*amp-4);const F=armp(sw(ph+.5),rad(95));limb(F,26,skin);leg(B);
 limb([[0,-6],up],66,shirt);line([[4,-40],[up[0]*.8+4,up[1]*.8]],12,band||IV);
 const hx=up[0]+20,hy=up[1]-62;limb([[up[0]+4,up[1]-10],[hx-4,hy+20]],26,skin);circ(hx,hy,45,skin,8);fs(P(`M${hx-46},${hy+8} C${hx-60},${hy-66} ${hx+36},${hy-72} ${hx+44},${hy-14} C${hx+14},${hy-22} ${hx-6},${hy-18} ${hx-14},${hy+10}Z`),hair,6);circ(hx+24,hy+2,5,MID);
 if(phones){line([[hx-12,hy+4],[hx-12,hy-52]],9,OR);box(hx-26,hy-14,26,42,11,OR,7)}
 leg(A);const N=arm!=null?armp(rad(arm),rad(8)):armp(sw(ph),rad(95));limb(N,28,skin);if(baton){const h=N[2];limb([[h[0]-28,h[1]+6],[h[0]+58,h[1]-14]],16,OR,6)}})}
// open palm / fist. curl per finger 0..1 (thumb first)
function hand(x,y,s,m,curl,{skin=SK[1],r=0,nail=null,cuff=CO}={}){const c=Array.isArray(curl)?curl:Array(5).fill(curl);at(x,y,[s*m,s],r,()=>{limb([[0,130],[0,290]],104,skin);box(-76,205,152,130,26,cuff,9);
 const F=[[-62,-34,-14,150],[-21,-52,-4,178],[22,-50,5,168],[60,-30,15,128]];const tip=[];for(let i=0;i<4;i++){const[fx,fy,a,l]=F[i],q=c[i+1],L=l*(1-.78*q),an=rad(a)*(1-q);tip.push([[fx,fy+20],[fx+Math.sin(an)*L,fy-Math.cos(an)*L]])}
 const th=c[0],T=[[-52,70],[mix(-112,-60,th),mix(18,30,th)],[mix(-150,14,th),mix(-50,38,th)]];
 box(-92,-60,184,210,56,MID);for(const f of tip)line(f,58,MID);if(th<.55)line(T,64,MID);box(-83,-51,166,192,48,skin);for(const f of tip){line(f,40,skin)}
 for(let i=0;i<4;i++){const q=c[i+1];if(q>.45)line([[F[i][0]-17,F[i][1]+2],[F[i][0]-17,F[i][1]+56]],0.01,MID);}
 for(let i=0;i<3;i++){const q=(c[i+1]+c[i+2])/2;if(q>.4){const xx=(F[i][0]+F[i+1][0])/2;line([[xx,-62],[xx,-2]],6,MID)}}
 if(th<.55)line(T,46,skin);else{line(T,62,MID);line(T,46,skin)}
 if(nail)for(let i=0;i<4;i++)if(c[i+1]<.5)circ(tip[i][1][0],tip[i][1][1]-4,13,Array.isArray(nail)?nail[i+1]:nail,0,MID,16)})}
// front face, centre (0,0), about 520 wide. o: open 0..1.2 per eye, brow raise, mouth name, look
function face(x,y,s,{skin=SK[0],eL=1,eR=1,bL=0,bR=0,ang=0,mouth='smile',lx=0,ly=0,hair='bun',hc=MID,phones=false,r=0,iris=PU,k=0,blush=true}={}){at(x,y,s,r,()=>{
 if(hair=='afro')for(let i=0;i<13;i++){const a=Math.PI*(1.02+.96*i/12)+(i==0?-.25:i==12?.25:0);circ(Math.cos(a)*265,-60+Math.sin(a)*250,105,hc,9)}
 if(hair=='afro')circ(0,-120,265,hc);
 if(hair=='bun'){circ(0,-385,95,hc,9)}
 if(hair=='long')fs(P('M-270,-80 C-330,-420 330,-420 270,-80 L300,330 C240,380 180,330 180,250 L-180,250 C-180,330 -240,380 -300,330Z'),hc);
 circ(-248,20,48,skin,9,MID,62);circ(248,20,48,skin,9,MID,62);
 fs(P('M-250,-60 C-255,-330 255,-330 250,-60 C258,170 150,320 0,320 C-150,320 -258,170 -250,-60Z'),skin);
 if(hair=='afro')fs(P('M-240,-100 C-225,-300 225,-300 240,-100 C130,-215 -130,-215 -240,-100Z'),hc,0);
 if(hair=='bun'||hair=='long')fs(P('M-256,-40 C-290,-370 290,-370 256,-40 C225,-150 150,-215 20,-225 C-120,-215 -225,-150 -256,-40Z'),hc);
 if(hair=='cap'){fs(P('M-262,-110 C-262,-380 262,-380 262,-110Z'),hc);fs(P('M-290,-116 C-150,-170 150,-170 290,-116 C300,-70 200,-86 0,-88 C-200,-86 -300,-70 -290,-116Z'),IV)}
 if(hair=='waves'){const C=[CO,PU,OR,DP,LV,MA,CO];for(let i=6;i>=0;i--){const e=i*26;const p=new Path2D();p.moveTo(-255-e*.25,-20);for(let a=0;a<=20;a++){const u=a/20,q=Math.PI*(1+u);p.lineTo(Math.cos(q)*(256+e*.35),-90+Math.sin(q)*(170+e*.9+Math.sin(u*9+i+k*.8)*13))}p.lineTo(255+e*.25,-20);p.bezierCurveTo(215,-190,-215,-190,-255-e*.25,-20);fs(p,C[i],i==6?18:0)}}
 if(blush){circ(-150,110,42,'rgba(255,90,60,.28)');circ(150,110,42,'rgba(255,90,60,.28)')}
 const eye=(ex,o,b,sd)=>{if(o<=.08)line([[ex-52,14],[ex-20,30],[ex+20,30],[ex+52,14]],15,MID);else{circ(ex,8,56,'#fff',9,MID,58*Math.min(1.25,o));g.save();const p=new Path2D();p.ellipse(ex,8,52,54*Math.min(1.25,o),0,0,TAU);g.clip(p);circ(ex+lx*24,8+ly*24,32,iris);circ(ex+lx*24,8+ly*24,16,MID);circ(ex+lx*24+10,-4+ly*24,8,'#fff');g.restore()}
  at(ex,-88-b*62,1,ang*sd,()=>line([[-54,10],[0,-8],[54,10]],25,hc==MID||hair=='waves'||hair=='cap'?MID:hc))};eye(-112,eL,bL,1);eye(112,eR,bR,-1);
 line([[-6,60],[-22,108],[8,114]],11,'rgba(25,25,35,.55)');
 const M={smile:()=>line([[-72,182],[-36,212],[0,220],[36,212],[72,182]],15,MID),flat:()=>line([[-56,200],[56,200]],15,MID),o:()=>{circ(0,205,44,'#7A2233',9,MID,58)},big:()=>{fs(P('M-104,165 C-60,180 60,180 104,165 C96,275 -96,275 -104,165Z'),'#7A2233');fs(P('M-90,172 C-50,184 50,184 90,172 L82,200 C40,210 -40,210 -82,200Z'),'#fff',0)},teeth:()=>{box(-98,165,196,78,34,'#fff',9);for(const q of[-50,0,50])line([[q,170],[q,238]],5,MID);line([[-94,204],[94,204]],5,MID)},kiss:()=>{circ(0,200,30,'#E0526A',9);line([[-10,200],[12,200]],7,MID)},tongue:()=>{line([[-80,178],[0,196],[80,178]],15,MID);fs(P('M-6,194 L74,184 C84,270 6,282 -6,194Z'),'#FF6F7D')},frown:()=>line([[-70,222],[-34,196],[0,190],[34,196],[70,222]],15,MID),hum:()=>line([[-40,200],[-14,192],[14,206],[40,196]],15,MID)};(M[mouth]||M.smile)();
 if(phones){line([[-272,0],[-262,-190],[-150,-330],[0,-362],[150,-330],[262,-190],[272,0]],50,MID);line([[-272,0],[-262,-190],[-150,-330],[0,-362],[150,-330],[262,-190],[272,0]],32,OR);for(const q of[-1,1]){box(q*285-46,-70,92,190,40,OR,9);box(q*285-20,-34,40,118,18,CO,0)}}})}
// perspective road used by the first-person scenes
const RY=720,RA=560,rp=(X,Z)=>[540+X/Z,RY+RA/Z];
function quadR(x0,x1,z0,z1,c){const p=new Path2D();for(const[x,z]of[[x0,z0],[x1,z0],[x1,z1],[x0,z1]])p.lineTo(...rp(x,z));fs(p,c,0)}
function road(s,ground,ln,cx=0){g.fillStyle=ground;g.fillRect(-W,RY,3*W,H);const q=g.createLinearGradient(0,RY,0,RY+420);q.addColorStop(0,'rgba(25,25,35,.45)');q.addColorStop(1,'rgba(25,25,35,0)');g.fillStyle=q;g.fillRect(-W,RY,3*W,420);for(const i of[-3,-2,-1,0,1,2])quadR((i+.5)*800+cx-11,(i+.5)*800+cx+11,.4,60,ln);g.save();for(let i=0;i<14;i++){const Z=1+i*2-(s%2);if(Z>.62){g.globalAlpha=.35*cl((Z-.6)/.3);quadR(-6000,6000,Z,Z+.05,ln)}}g.restore()}
const bubble=(x,y,w,h,c,tail=-1)=>{const p=new Path2D();p.roundRect(x-w/2,y-h/2,w,h,h/2.2);fs(p,c,9);const t=P(`M${x+tail*w*.3},${y+h/2-14} L${x+tail*w*.42},${y+h/2+44} L${x+tail*w*.12},${y+h/2-10}Z`);fs(t,c,9);const q=new Path2D();q.roundRect(x-w/2+5,y-h/2+5,w-10,h-10,h/2.4);fs(q,c,0)};
function video(v){v.cues.sort((a,b)=>a.b-b.b);V.push(v)}
// loops every video: the opening frame grows back in over the last beats
function drawVideo(v,k){g.setTransform(1,0,0,1,0,0);g.globalAlpha=1;g.save();v.draw(k);g.restore();const o=v.loop??1.6,a=v.beats-o;if(k>a){g.save();g.beginPath();g.arc(540,1150,1500*ss(a,v.beats-.1,k)+1,0,TAU);g.clip();v.draw(0);g.restore()}}
if(typeof module!='undefined')module.exports={V};
