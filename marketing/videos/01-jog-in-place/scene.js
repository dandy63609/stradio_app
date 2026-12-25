const c=document.getElementById('c'),g=c.getContext('2d',{willReadFrequently:true});
const T=CH.T,N=CH.N,D=N*T,W=1080,H=1920,HY=720,A=560,LX=165;
const MID='#191923',IV='#F5F0E8',CORAL='#FF765F',VIO='#A995DB',PLUM='#46509E';
const cl=(x,a=0,b=1)=>Math.max(a,Math.min(b,x)),mix=(a,b,k)=>a+(b-a)*k,ss=(a,b,x)=>{x=cl((x-a)/(b-a));return x*x*(3-2*x)};
const lerpK=(x,p)=>{for(let i=1;i<p.length;i++)if(x<=p[i][0]){const[a,u]=p[i-1],[b,v]=p[i];return mix(u,v,ss(a,b,x))}return p[p.length-1][1]};
// ground speed (depth units per second), integrated into distance S
const speed=k=>lerpK(k,[[0,2.1],[19,2.1],[22,3.1],[24,3.7],[55.2,3.7],[56,0],[61.7,0],[62.6,3.7],[83,3.7],[85.5,2.1],[88,2.1]]);
const Q=20000,cum=new Float64Array(Q+1);for(let i=0;i<Q;i++)cum[i+1]=cum[i]+speed((i+.5)/Q*N)*D/Q;
const SD=cum[Q];const S=t=>{const w=Math.floor(t/D);let x=(t/D-w)*Q,i=Math.floor(x);return w*SD+mix(cum[i],cum[Math.min(Q,i+1)],x-i)};
const notes=[];for(const w of[-1,0,1])for(const[k,f]of CH.steps)notes.push({t:k*T+w*D,s:S(k*T)+w*SD,k,f});
const hits={L:[],R:[]};for(const n of notes)for(const f of n.f=='B'?['L','R']:[n.f])hits[f].push(n);
const pt=(X,Z)=>[W/2+X/Z,HY+A/Z];
const sole=[];// unit sole outline: x in px at Z=1, z in depth units; mirrored for right
{const p=[[-6,.27],[30,.245],[52,.17],[56,.08],[46,-.02],[36,-.09],[38,-.17],[30,-.235],[0,-.262],[-30,-.24],[-40,-.17],[-42,-.06],[-56,.06],[-60,.15],[-42,.235]];
const n=p.length;for(let i=0;i<n;i++)for(let j=0;j<5;j++){const u=j/5,a=p[(i+n-1)%n],b=p[i],d=p[(i+1)%n],e=p[(i+2)%n],f=q=>.5*(2*b[q]+(d[q]-a[q])*u+(2*a[q]-5*b[q]+4*d[q]-e[q])*u*u+(3*b[q]-a[q]-3*d[q]+e[q])*u*u*u);sole.push([f(0),f(1)])}}
function solePath(side,Z,k=1){const m=side=='L'?1:-1,cx=side=='L'?-LX:LX;g.beginPath();for(const[x,z]of sole){const[a,b]=pt(cx+m*x*k-m*105*z*k,Math.max(.3,Z+z*k));g.lineTo(a,b)}g.closePath()}
function quad(x0,x1,z0,z1){g.beginPath();for(const[x,z]of[[x0,z0],[x1,z0],[x1,z1],[x0,z1]])g.lineTo(...pt(x,z));g.closePath()}
const grey=(hex,k)=>{const v=[1,3,5].map(i=>parseInt(hex.substr(i,2),16)),y=v[0]*.3+v[1]*.59+v[2]*.11;return`rgb(${v.map(q=>Math.round(mix(q,y*.55+22,k)))})`};
const BC=['#FF765F','#5B2A86','#FF9A66','#2A2550','#8A5BD6','#B0567F','#FF5A3C','#3A2468','#A995DB','#1F1D3D','#FF765F','#6A3FB5','#C9688A','#2A2550'];
const BH=[26,34,18,40,30,22,28,44,24,46,20,38,26,52];
function ribbons(t,k,night){
 // openness = how much music there is
 const open=night?lerpK(k,[[0,1],[24,.35],[26,1.05],[28,1],[55.8,1],[57.5,.2],[62,.2],[64,.45],[65.5,1.1],[67,1],[88,1]]):lerpK(k,[[0,.09],[16,.1],[23,.3],[24,.3],[84,.3],[87.9,.09]]);
 const dull=night?ss(56,57.2,k)*(1-ss(63.4,64.4,k)):0;
 const ph=S(t)*2*Math.PI*3/SD*2;// whole turns per loop
 const beat=(k%2),snare=(k>24&&k<56||k>64&&k<84)?Math.exp(-((k+2)%4<0?9:((k-2)%4))*1.6):0;
 const n=BC.length;let cum=0;const tops=BH.map(h=>cum+=h);
 for(let i=n-1;i>=0;i--){g.beginPath();g.moveTo(-10,HY+4);
  for(let x=-10;x<=W+10;x+=15){const u=(x-540)/540,b=tops[i],q=i/n;
   const base=b*(.42+1.05*u*u);
   const wob=(Math.sin(u*2.6+ph+i*.32)*34+Math.sin(u*5.1-ph*2+i*.55)*15+Math.sin(u*9+ph*3+i*.9)*5*(1+snare))*(.25+q)*(.75+.5*u*u);
   g.lineTo(x,HY-Math.max(0,(base+wob)*open*(1+.07*snare)+4))}
  g.lineTo(W+10,HY+4);g.closePath();g.fillStyle=grey(BC[i],dull*.85);g.fill()}
}
function shoe(side,t,night){
 const hs=hits[side];let i=0;while(i<hs.length-1&&hs[i+1].t<=t)i++;const p=hs[i],n=hs[i+1];
 const gap=n.t-p.t,fl=Math.min(gap,1.35*T*(gap>1.5*T?1.25:1)),lift0=n.t-fl;// waits planted, then lifts
 let h=0;if(t>lift0){const u=(t-lift0)/fl;h=Math.pow(Math.sin(Math.PI*Math.pow(u,.8)),.9)}
 if(n.f=='B')h*=1.35;if(gap<1.2*T)h*=.75;
 const since=t-p.t,sq=since<.12?Math.sin(since/.12*Math.PI)*.07:0;
 const m=side=='L'?1:-1,cx=W/2+(side=='L'?-LX:LX),cy=HY+A+38;
 // shadow
 g.save();g.globalAlpha=.42-.2*cl(h);g.fillStyle='#0d0c16';solePath(side,1-.02,1.12-.18*cl(h));g.translate(8*h,14+22*h);g.fill();g.restore();
 g.save();g.translate(cx,cy-64*h);g.transform(1,0,-m*.11,1,0,0);g.scale(m*(1+.15*h+sq),(1+.15*h)-sq);g.rotate(-.05-.04*h);
 g.lineJoin=g.lineCap='round';const P=s=>new Path2D(s);
 const ac=side=='L'?CORAL:VIO;
 // outsole, upper
 const out=P('M-8,-176 C30,-178 62,-140 66,-84 C69,-40 52,-6 50,40 C50,90 56,120 46,158 C36,190 -36,190 -46,158 C-56,120 -50,76 -56,30 C-62,-14 -76,-50 -72,-96 C-67,-146 -44,-174 -8,-176Z');
 g.fillStyle=ac;g.fill(out);g.strokeStyle=MID;g.lineWidth=9;g.stroke(out);
 const up=P('M-8,-158 C22,-160 47,-128 51,-82 C53,-40 38,-6 37,40 C37,86 42,116 34,146 C26,168 -26,168 -34,146 C-42,116 -36,76 -42,30 C-48,-14 -60,-50 -57,-94 C-52,-134 -36,-156 -8,-158Z');
 g.fillStyle=IV;g.fill(up);
 g.save();g.clip(up);
 g.fillStyle='#DDD5C9';g.fill(P('M-80,-180 L80,-180 L80,-116 C40,-84 -30,-84 -80,-112Z'));// toe cap
 g.fillStyle=ac;g.fill(P('M80,-40 C40,-20 22,30 40,92 L80,92Z'));g.fill(P('M-80,-30 C-40,-6 -30,40 -44,96 L-80,96Z'));// side flashes
 g.fillStyle=MID;g.fill(P('M80,0 C54,14 34,40 42,70 L80,70Z'));g.fill(P('M-80,10 C-54,24 -38,50 -46,74 L-80,74Z'));
 g.restore();
 g.fillStyle='#CFC6BA';g.fill(P('M-27,-84 C-10,-94 14,-94 26,-82 L22,44 L-26,44Z'));// tongue
 g.strokeStyle=MID;g.lineWidth=10;for(let j=0;j<5;j++){const y=-70+j*25;g.beginPath();g.moveTo(-29,y);g.lineTo(26,y+8);g.stroke()}
 g.lineWidth=7;g.stroke(P('M0,42 C-34,18 -44,44 -4,46 C34,20 44,46 0,44'));
 // collar + sock
 g.fillStyle=MID;g.beginPath();g.ellipse(0,104,39,52,0,0,7);g.fill();
 g.fillStyle=ac;g.beginPath();g.ellipse(0,112,31,42,0,0,7);g.fill();
 g.strokeStyle='rgba(25,25,35,.35)';g.lineWidth=5;for(const r of[.72,.42]){g.beginPath();g.ellipse(0,114,31*r,42*r,0,0,7);g.stroke()}
 g.restore();
}
function text(s,y,size,col,out,pop=1,weight=800){g.save();g.translate(W/2,y);g.scale(pop,pop);g.font=`${weight} ${size}px S`;g.textAlign='center';g.textBaseline='alphabetic';g.letterSpacing=(-size*.025)+'px';if(out){g.lineJoin='round';g.strokeStyle=out;g.lineWidth=size*.16;g.strokeText(s,0,0)}g.fillStyle=col;g.fillText(s,0,0);g.restore()}
// [from,to,lines]
const TX=[[0,16,['JOG IN PLACE','TO THE BEAT']],[16,20,['GET READY']],[20,23,['FASTER']],[23,24,['JUMP!']],[24,31,['RUN!']],[31,39.2,['190 STEPS','A MINUTE']],[39.2,48,['LEFT LEFT','RIGHT RIGHT']],[48,54,['KEEP GOING']],[54,56,['ALMOST...']],[56,60,['FREEZE!']],[60,64,['WAIT FOR IT']],[64,72,['GO GO GO!']],[72,80,['DON\u2019T STOP']],[80,88,['DID YOU','KEEP UP?']]];
TX[6][2]=['RIGHT RIGHT','LEFT LEFT'];
function scene(t,night){
 const k=t/T,s=S(t);
 g.fillStyle=night?MID:IV;g.fillRect(0,0,W,H);
 ribbons(t,k,night);
 // running track
 g.fillStyle=night?'#262244':CORAL;g.fillRect(0,HY,W,H-HY);
 const gr=g.createLinearGradient(0,HY,0,HY+420);gr.addColorStop(0,night?'rgba(25,25,35,.75)':'rgba(181,61,40,.45)');gr.addColorStop(1,'rgba(0,0,0,0)');g.fillStyle=gr;g.fillRect(0,HY,W,420);
 g.fillStyle=night?'#6E63A8':IV;for(const X of[-3,-2,-1,0,1,2].map(i=>(i+.5)*800)){quad(X-11,X+11,.4,60);g.fill()}
 // cross line every bar of running distance, so speed is readable
 g.fillStyle=night?'rgba(169,149,219,.22)':'rgba(245,240,232,.38)';const u=SD/Math.round(SD/4);for(let i=Math.floor((s-1)/u);i<(s+30)/u;i++){const Z=1+i*u-s;if(Z>.6){g.globalAlpha=cl((Z-.6)/.3);quad(-6000,6000,Z,Z+.05);g.fill();g.globalAlpha=1}}
 // landing targets
 for(const f of['L','R']){solePath(f,1,1.14);g.lineWidth=7;g.strokeStyle=night?(f=='L'?CORAL:VIO):(f=='L'?MID:IV);g.globalAlpha=.75;g.stroke();g.globalAlpha=1}
 // footprints, far to near
 for(let i=notes.length-1;i>=0;i--){const n=notes[i],Z=1+n.s-s;if(Z<.5||Z>14)continue;const past=t>=n.t;
  const a=cl((14-Z)/4)*(past?cl((Z-.62)/.3)*.5:1);g.globalAlpha=a;
  if(n.f=='B'&&!past){const w=.05;g.fillStyle=night?IV:MID;quad(-LX,LX,Z-w,Z+w);g.fill()}
  for(const f of n.f=='B'?['L','R']:[n.f]){solePath(f,Z,1.12);g.fillStyle=night?(f=='L'?CORAL:VIO):(f=='L'?MID:IV);g.fill();
   // tread
   g.fillStyle=night?'#262244':CORAL;const cx=f=='L'?-LX:LX;for(const[z,w]of[[.17,30],[.09,38],[.01,30],[-.13,20],[-.19,18]]){const o=(f=='L'?-1:1)*105*z;quad(cx+o-w,cx+o+w,Z+z-.013,Z+z+.013);g.fill()}}
  g.globalAlpha=1}
 // impact rings + sparks
 for(const n of notes){const d=t-n.t;if(d<0||d>.42)continue;const e=1-Math.pow(1-d/.42,3);for(const f of n.f=='B'?['L','R']:[n.f]){const x=W/2+(f=='L'?-LX:LX),y=HY+A+10,big=n.f=='B'?1.35:1,col=night?(f=='L'?CORAL:VIO):(f=='L'?MID:IV);
  g.save();g.globalAlpha=1-d/.42;g.strokeStyle=col;g.lineWidth=16*(1-e)+3;g.beginPath();g.ellipse(x,y,(110+130*e)*big,(150+60*e)*big*.82,0,0,7);g.stroke();
  g.lineWidth=9;g.lineCap='round';for(let j=0;j<10;j++){const a=j/10*6.283+(n.k%3)*.3,r0=(130+120*e)*big,r1=r0+44*(1-e);g.beginPath();g.moveTo(x+Math.cos(a)*r0,y+Math.sin(a)*r0*.85);g.lineTo(x+Math.cos(a)*r1,y+Math.sin(a)*r1*.85);g.stroke()}g.restore()}}
 shoe('L',t,night);shoe('R',t,night);
 // words
 const fg=night?IV:MID;for(const[a,b,L]of TX){if(k<a||k>=b)continue;const d=(k-a)*T,pop=a==0?1:1+.28*Math.exp(-d*16)*Math.cos(d*22);const one=L.length==1,sz=one?(L[0].length>9?116:148):(L[0].length>10?114:120);L.forEach((x,i)=>text(x,one?390:322+i*124,sz,(L[0]=='RIGHT RIGHT')?(i?CORAL:VIO):fg,night?MID:IV,pop))}
}
function wipe(t,night,r){g.save();if(r!=null){g.beginPath();g.arc(W/2,HY+A,r,0,7);g.clip()}scene(t,night);g.restore()}
window.draw=t=>{const k=t/T;g.setTransform(1,0,0,1,0,0);
 let b=0;for(const n of notes){const d=t-n.t;if(d>=0&&d<.25)b=Math.max(b,(n.f=='B'?1:.35)*Math.exp(-d*14)*Math.sin(d*40+1.2))}
 const z=1.012+.008*b;g.translate(W/2,1280);g.scale(z,z);g.translate(-W/2,-1280+9*b);
 const R=1750;
 if(k<24||k>=88)wipe(t,false);else if(k<26.2){scene(t,false);wipe(t,true,R*ss(0,1,(k-24)/2.2*1)+30)}else if(k<84.2)scene(t,true);else if(k<87){scene(t,true);wipe(t,false,R*ss(84.2,87,k)+1)}else scene(t,false)};
window.ready=document.fonts.load('800 100px S').then(()=>document.fonts.load('600 40px S')).then(()=>1);
