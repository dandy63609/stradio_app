// 02-18: games played with a body part. b = beat, s = sound, m = semitones above the key
const Q=(bs,o={})=>bs.map((b,i)=>({b,...(typeof o=='function'?o(i,b):o)}));

{ // 02 two fingers run along a desk and jump over things
const jumps=[12,20,27,31,39,43,47,53,57],air=b=>jumps.find(j=>b>j&&b<j+2),st=range(0,64).filter(b=>!air(b));
const cues=[...Q(st,(i,b)=>({s:jumps.includes(b-2)?'step':'wood',f:b%2})),...Q(jumps,{s:'boing',j:1,m:0})];
const items=[(x,y)=>{box(x-20,y-190,40,190,8,OR,9);fs(P(`M${x-20},${y-190} L${x},${y-240} L${x+20},${y-190}Z`),IV)},(x,y)=>{box(x-75,y-130,150,130,18,VI,9);line([[x+75,y-100],[x+118,y-90],[x+112,y-45],[x+75,y-35]],18,MID)},(x,y)=>{box(x-110,y-48,220,48,8,PU,9);box(x-95,y-96,190,48,8,IV,9);box(x-105,y-140,205,44,8,CO,9)}];
video({n:2,slug:'finger-run',bpm:140,beats:64,style:'lari',key:61,src:16,levels:[[0,1],[8,3],[60,1]],cues,draw(k){fill(VI);waves(1010,.8,k,{side:1.1,punch:hit(Q(range(8,60,2)),k)});g.fillStyle=IV;g.fillRect(0,1000,W,30);
 g.fillStyle=PL;g.fillRect(0,1330,W,700);g.fillStyle=OR;g.fillRect(0,1010,W,330);g.fillStyle=MID;g.fillRect(0,1326,W,9);const pps=330;for(let i=-2;i<8;i++){const x=((i*210-k*pps)%1470+1470)%1470-200;box(x,1060,110,14,7,'rgba(25,25,35,.18)')}
 jumps.forEach((j,i)=>{const x=430+(j+1-k)*pps;if(x>-200&&x<1300)items[i%3](x,1330)});
 const j=jumps.find(q=>k>=q&&k<q+2);const h=j!=null?Math.sin((k-j)/2*Math.PI)*265:0,ph=j!=null?.72+.1*Math.sin((k-j)*3):k/2,L=118;
 at(430,1330-h,.9,j!=null?-.12:0,()=>{const A=legPts(ph,L,.8),B=legPts(ph+.5,L,.8),low=Math.max(A[2][1],B[2][1])+22;g.translate(0,-low);const sk=SK[1];limb([[-150,-330],[-60,-110]],120,sk);limb([B[0],B[1],B[2]],46,'#CF9E78');
  box(-104,-150,190,180,64,sk,9);limb([[-70,-10],[-104,40],[-66,62]],42,sk);limb([[-34,8],[-58,58],[-24,70]],42,sk);limb([A[0],A[1],A[2]],48,sk);circ(A[2][0]+9,A[2][1]+4,12,CO);limb([[60,-90],[104,-30],[84,14]],42,sk);at(-120,-260,1,.38,()=>box(-86,-60,172,96,24,CO,9))});
 circ(430,1346,90-h*.12,'rgba(25,25,35,.35)',0,MID,14);const ex=prev(cues,k);if(ex&&!ex.j)burst(430,1330,since(cues,k)*1.6,IV,60,7);
 caps(k,[[0,8,'RUN WITH|TWO FINGERS'],[8,11,'ON ANY TABLE'],[11,16,'JUMP!'],[16,19,'KEEP RUNNING'],[19,23,'JUMP!'],[26,34,'JUMP JUMP!'],[34,38,'FASTER HANDS'],[38,50,'JUMP JUMP|JUMP!'],[50,56,'LAST ONES'],[56,64,'DID YOUR|FINGERS TRIP?']],MID,VI)}})}

{ // 03 do not blink until the drop, then blink on the beat
const bl=[...range(32,40,2),...range(44,52,2)],wL=[40,42],wR=[41,43],cues=[...Q(range(0,30,2),{s:'tick',v:.5}),{b:28,s:'rise'},...Q(bl,{s:'step+snap',e:'B'}),...Q(wL,{s:'pop',m:0,e:'L'}),...Q(wR,{s:'pop',m:7,e:'R'}),...Q([52,52.5,53,53.5,54],{s:'step+snap',e:'B'})];
video({n:3,slug:'dont-blink',bpm:122,beats:60,style:'house',key:57,levels:[[0,1],[16,2],[30,0],[32,3],[56,1]],cues,draw(k){const late=k>=32;fill(late?NI:CO);if(late)waves(1920,1.5,k,{punch:hit(cues,k)});else waves(1920,.35,k);
 const pain=ss(6,30,k)*(1-ss(31,32,k)),q=(e)=>{const c=cues.filter(c=>c.e&&(c.e==e||c.e=='B'));return 1-bump(c,k,.2,.3)},sh=pain*Math.sin(k*37)*7;
 [['L',285],['R',795]].forEach(([e,x],i)=>{const o=late?q(e):1.12+.1*pain*Math.sin(k*9),y=1000;at(x+sh,y,1,0,()=>{circ(0,0,232,SK[2],0,MID,300);const p=new Path2D();p.ellipse(0,0,212,Math.max(4,205*o),0,0,TAU);if(o>.1){fs(p,'#fff',12);g.save();g.clip(p);for(let v=0;v<14;v++){const a=v/14*TAU+i;g.globalAlpha=pain;line([[Math.cos(a)*210,Math.sin(a)*210],[Math.cos(a+.1)*(165-30*pain),Math.sin(a+.1)*(165-30*pain)],[Math.cos(a)*(150-40*pain),Math.sin(a)*(150-40*pain)]],6,'#E5384B');g.globalAlpha=1}
  const lx=keys(k,[[8,0],[9,-50],[12,50],[14,0],[18,0],[19,45],[22,-45],[24,0]]);circ(lx,0,112,VI,10);circ(lx,0,112*.52,MID);circ(lx+36,-38,24,'#fff');g.restore()}else line([[-200,0],[-90,42],[90,42],[200,0]],18,MID);
  for(const u of[-.75,-.4,0,.4,.75])line([[u*205,-Math.sqrt(1-u*u)*205*o-6],[u*245,-Math.sqrt(1-u*u)*205*o-56+(1-o)*110]],14,MID);line([[-180,-330-40*pain],[0,-372-50*pain],[180,-330-40*pain]],38,MID)})});
 if(pain>.35){const d=(k*.3)%1;g.globalAlpha=1-d;circ(170,1240+d*220,24,'#BFE3FF',7,MID,34);g.globalAlpha=1}
 if(!late){const n=Math.max(0,32-k)*60/122;txt(n.toFixed(1),540,1520,150,IV,{out:MID})}
 caps(k,[[0,8,'DON\u2019T BLINK|UNTIL THE DROP'],[8,16,'STILL OPEN?'],[16,24,'IT STINGS,|I KNOW'],[24,30,'ALMOST'],[30,32,'...'],[32,40,'BLINK!'],[40,44,'LEFT RIGHT|LEFT RIGHT'],[44,52,'BLINK!'],[52,55,'FAST!'],[55,60,'DID YOU|LAST?']],late?IV:MID,late?NI:CO)}})}

{ // 04 eyes follow the ball, head stays still
const A=[[150,640],[880,640],[150,1500],[880,1500],[150,1070],[880,1070],[515,620],[515,1520]];const seq=[[0,4],[2,5],[4,4],[6,5],[8,6],[10,7],[12,6],[14,7],[16,0],[17,3],[18,0],[19,3],[20,1],[21,2],[22,1],[23,2],[24,0],[25,1],[26,3],[27,2],[28,0],[29,1],[30,3],[31,2],[32,6],[33,5],[34,7],[35,4],[36,6],[37,4],[38,7],[39,5],[40,0],[40.5,1],[41,3],[41.5,2],[42,0],[42.5,1],[43,3],[43.5,2],[44,6],[46,7]];
const cues=seq.map(([b,p],i)=>({b,p,s:'note',m:[0,7,3,10,5,12,15,-2][p]}));const pos=k=>{const a=prev(cues,k)||cues[0],n=next(cues,k)||a,d=n.b-a.b||1,u=ss(0,1,cl((k-a.b)/d*1.12-.12)),p=A[a.p],q=A[n.p];return[mix(p[0],q[0],u),mix(p[1],q[1],u)-Math.sin(u*Math.PI)*60*(d>1?1:.4)]};
video({n:4,slug:'eyes-only',bpm:108,beats:48,style:'synth',key:57,levels:[[0,1],[8,2],[16,3],[44,1]],cues,draw(k){fill(DP);for(let i=0;i<9;i++)ring(515,1070,((i*110+k*28)%990)+20,PU,8,.5);
 for(const p of A)ring(p[0],p[1],64,'rgba(245,240,232,.28)',7);const p=pos(k),lx=cl((p[0]-515)/330,-1,1),ly=cl((p[1]-1070)/380,-1,1);
 face(515,1060,.52,{skin:SK[3],hair:'cap',hc:CO,lx:lx*1.05,ly:ly*1.05,mouth:k>40&&k<44?'teeth':'flat',iris:MID});
 for(let i=9;i>0;i--){const q=pos(Math.max(0,k-i*.045));g.globalAlpha=.09*(10-i)*.6;circ(q[0],q[1],58-i*3.5,OR)}g.globalAlpha=1;const c=prev(cues,k);burst(...A[c.p],since(cues,k)*1.3,IV,75,8);orb(p[0],p[1],60,CO);
 caps(k,[[0,8,'HEAD STILL|EYES ONLY'],[8,16,'UP AND DOWN'],[16,24,'CORNERS'],[24,32,'ALL FOUR'],[32,40,'DON\u2019T MOVE|YOUR HEAD'],[40,44,'TOO FAST?'],[44,48,'DID YOUR|HEAD MOVE?']],IV,DP)}})}

{ // 05 nod
const cues=[...Q(range(0,16,2),{s:'step'}),...Q(range(16,32),{s:'step'}),...Q([32,33,34,34.5,35,36,37,38,38.5,39],{s:'step'}),{b:41,s:'rise',x:1},...Q([44,46,48,50],{s:'step+clap',big:1})].filter(Boolean),nod=cues.filter(c=>!c.x);
video({n:5,slug:'nod',bpm:104,beats:54,style:'funk',key:55,levels:[[0,2],[16,3],[40,1],[44,3],[52,1]],cues,draw(k){fill(OR);const p=hit(nod,k,3);for(let i=0;i<8;i++)ring(540,1080,300+((i*140+k*70)%1120),IV,16+10*p,.55*(1-((i*140+k*70)%1120)/1120));waves(1920,.9,k,{punch:p});
 const n=bump(nod,k,.4,.55),big=k>=43.6&&k<52?1.8:1,y=1060+n*80*big;limb([[540,1420],[540,1640]],190,SK[0]);box(210,1560,660,500,190,PU,10);
 at(540,y,[1,1-.07*n*big],0,()=>face(0,0,1.02,{skin:SK[0],hair:'waves',k,phones:true,eL:k>43.5||n>.6?0:.8,eR:k>43.5||n>.6?0:.8,ly:n,mouth:k>43.5?'big':'smile'}));
 const nx=next(nod,k);if(nx){const d=nx.b-k;if(d<1.6)for(const s of[-1,1]){const x=540+s*(330+d*190);arrow(x,1070,.62,s>0?Math.PI:0,CO)}}
 caps(k,[[0,16,'NOD WITH ME'],[16,32,'NOW DOUBLE'],[32,40,'CATCH THE|EXTRA ONES'],[40,44,'HOLD STILL'],[44,52,'BIG NODS!'],[52,54,'NICE NECK']],MID,OR)}})}

{ // 06 bounce the ball from shoulder to shoulder
const seq=[...range(0,16,2).map((b,i)=>[b,i%2]),...range(16,32).map((b,i)=>[b,i%2]),[32,0],[32.5,0],[33,1],[34,0],[34.5,0],[35,1],[36,1],[36.5,1],[37,0],[38,1],[38.5,1],[39,0],...range(40,52).map((b,i)=>[b,i%2])];const cues=seq.map(([b,f])=>({b,f,s:'step+pop',m:f?7:0,p:f?.6:-.6}));
video({n:6,slug:'shoulders',bpm:128,beats:56,style:'garage',key:58,levels:[[0,1],[8,2],[16,3],[52,1]],cues,draw(k){fill(CO);waves(1100,1.05,k,{side:1.5,punch:hit(cues,k)});g.fillStyle=PU;g.fillRect(0,1096,W,900);waves(1096,.5,k,{dir:1,side:.4});
 const L=bump(cues.filter(c=>!c.f),k,.3,.5),Rr=bump(cues.filter(c=>c.f),k,.3,.5);const yl=1330-L*110,yr=1330-Rr*110;limb([[520,1180],[520,1380]],150,SK[3]);
 fs(P(`M520,1330 C420,1330 330,${yl-10} 230,${yl} C110,${yl+30} 80,1560 70,2000 L970,2000 C960,1560 930,${yr+30} 810,${yr} C710,${yr-10} 620,1330 520,1330Z`),IV,10);fs(P('M430,1322 C450,1420 590,1420 610,1322 C590,1350 450,1350 430,1322Z'),CO);line([[520,1420],[520,2000]],9,'rgba(25,25,35,.25)');
 face(520,1010,.74,{skin:SK[3],hair:'long',hc:DP,lx:(Rr-L),r:(L-Rr)*-.09,mouth:'smile',eL:1,eR:1});
 const a=prev(cues,k)||cues[0],n=next(cues,k)||{b:a.b+2,f:1-a.f},d=n.b-a.b,u=cl((k-a.b)/d),X=f=>f?820:220,Y=1250,h=a.f==n.f?170:520;orb(mix(X(a.f),X(n.f),u),Y-Math.sin(u*Math.PI)*h-(1-u)*(a.f?Rr:L)*90,62,VI,.25*hit(cues,k,12));
 caps(k,[[0,8,'BOUNCE IT WITH|YOUR SHOULDERS'],[8,16,'LEFT. RIGHT.'],[16,32,'SPEED UP'],[32,40,'TWO ON|EACH SIDE'],[40,52,'DON\u2019T DROP IT'],[52,56,'DID IT FALL?']],MID,CO)}})}

{ // 07 eyebrows as trampolines
const T=[[0,'B'],[4,'B'],[8,'L'],[10,'R'],[12,'L'],[14,'R'],[16,'B'],[18,'B'],[20,'L'],[21,'R'],[22,'B'],[24,'L'],[25,'L'],[26,'R'],[27,'R'],[28,'B'],[29,'B'],[30,'L'],[31,'R'],[32,'L'],[33,'R'],[34,'L'],[35,'R'],[36,'B'],[37,'B'],[38,'B'],[39,'B'],[40,'L'],[41,'R'],[42,'L'],[43,'R'],[44,'B']];const cues=T.map(([b,e])=>({b,e,s:'boing',m:e=='L'?0:e=='R'?5:10}));
video({n:7,slug:'eyebrows',bpm:112,beats:48,style:'log',key:57,levels:[[0,1],[8,2],[16,3],[44,1]],cues,draw(k){fill(VI);for(let i=0;i<7;i++){const x=(i*190+k*24)%1330-120;g.fillStyle='rgba(245,240,232,.2)';g.fillRect(x,0,80,H)}
 const f=e=>bump(cues.filter(c=>c.e==e||c.e=='B'),k,.28,.5),l=f('L'),r=f('R');face(540,1270,1.72,{skin:SK[2],hair:'none',bL:l*1.1,bR:r*1.1,eL:1+l*.2,eR:1+r*.2,ly:-.5,mouth:l>.5&&r>.5?'o':'smile',iris:'#6b4226'});
 for(const[e,x,y]of[['L',-1,0],['R',1,0]])at(540+x*193,1119-(e=='L'?l:r)*105,1,x*-.04,()=>{line([[-128,20],[0,-18],[128,20]],74,MID);line([[-122,18],[0,-18],[122,18]],50,PU);for(let i=-3;i<=3;i++)line([[i*34-8,16-Math.abs(i)*-1],[i*34+8,-26+Math.abs(i)*5]],8,LV)});
 for(const c of cues){const d=c.b-k;if(d>2.6||d<-.8)continue;for(const e of c.e=='B'?['L','R']:[c.e]){const x=540+(e=='L'?-193:193),y=d>0?1000-d*330:920-Math.sin(-d*3)*300;if(y<530)continue;g.globalAlpha=cl((y-530)/80);orb(x+(d<0?(e=='L'?-1:1)*-d*330:0),y,50,e=='L'?CO:OR,d<0&&d>-.1?.3:0);g.globalAlpha=1}}
 caps(k,[[0,8,'RAISE YOUR|EYEBROWS'],[8,16,'ONE AT A TIME'],[16,24,'BOTH!'],[24,32,'KEEP UP'],[32,36,'LEFT RIGHT'],[36,40,'UP UP UP UP'],[40,44,'ALMOST'],[44,48,'CAN YOU DO|ONE AT A TIME?']],MID,VI)}})}

{ // 08 pat your legs, clap your hands
const bar=[[0,'P'],[1,'C'],[2,'P'],[2.5,'P'],[3,'C']],bar2=[[0,'P'],[.5,'P'],[1,'C'],[2,'P'],[2.5,'P'],[3,'C'],[3.5,'C']];const cues=[];for(let b=4;b<44;b+=4)for(const[o,t]of(b>=28&&b<40?bar2:bar))cues.push({b:b+o,t,s:t=='P'?'thump':'clap',v:1.25});
video({n:8,slug:'pat-clap',bpm:100,beats:48,style:'funk',key:59,mot:2,levels:[[0,0],[12,2],[20,3],[44,1]],cues,draw(k){fill(IV);waves(700,.75,k,{side:1.6});g.fillStyle=PL;g.fillRect(0,694,W,H);
 const p=bump(cues.filter(c=>c.t=='P'),k,.16,.3),c=bump(cues.filter(c=>c.t=='C'),k,.2,.3),X=c*230,Yp=p*120;fs(P('M90,1650 C120,1300 260,1230 400,1240 L430,1960 L60,1960Z'),CO,10);fs(P('M990,1650 C960,1300 820,1230 680,1240 L650,1960 L1020,1960Z'),CO,10);
 for(const m of[1,-1])hand(540-m*(265-X),1010+Yp-c*40,.78,-m,0,{skin:SK[0],r:m*(.12-.34*c)*-1,cuff:OR});if(c>.6)burst(540,900,since(cues.filter(q=>q.t=='C'),k)*1.4,IV,150,12);if(p>.3)for(const x of[275,805])burst(x,1180,since(cues.filter(q=>q.t=='P'),k)*1.5,OR,90,8);
 box(-20,1375,1120,190,0,MID);circ(270,1470,82,null,10,IV);for(const q of cues){const x=270+(q.b-k)*225;if(x<-90||x>1180)continue;const past=q.b<k;g.globalAlpha=past?cl(1-(k-q.b)*3):1;const s=past?1+(k-q.b)*1.2:1;circ(x,1470,52*s,q.t=='P'?CO:VI,8);txt(q.t=='P'?'PAT':'CLAP',x,1482,32*s,MID);g.globalAlpha=1}
 caps(k,[[0,4,'PAT YOUR LEGS|CLAP YOUR HANDS'],[4,12,'PAT. CLAP.|PAT-PAT CLAP.'],[12,20,'AGAIN'],[20,28,'WITH THE BAND'],[28,40,'NEW ONE!|DOUBLE UP'],[40,44,'BACK TO EASY'],[44,48,'YOU\u2019RE THE|DRUMMER NOW']],MID,IV)}})}

{ // 09 catch: balls fly in, close your hand on the beat
const S=[[4,'L'],[6,'R'],[8,'L'],[10,'R'],[12,'B'],[14,'B'],...range(16,24).map(b=>[b,b%2?'R':'L']),[24,'B'],[26,'B'],[27,'B'],[28,'L'],[28.5,'L'],[29,'R'],[29.5,'R'],[30,'B'],[31,'B'],...range(32,40).map(b=>[b,'LLRRLRLR'[b-32]]),[40,'B'],[41,'B'],[42,'B'],[43,'B'],[44,'B']];const cues=S.map(([b,e])=>({b,e,s:'step+pop',m:e=='L'?0:e=='R'?3:7}));
video({n:9,slug:'catch',bpm:120,beats:50,style:'house',key:60,mot:1,levels:[[0,1],[8,2],[16,3],[46,1]],cues,draw(k){fill(PU);for(let i=0;i<18;i++){const a=i/18*TAU+k*.03,p=new Path2D();p.moveTo(540,760);p.lineTo(540+Math.cos(a)*1700,760+Math.sin(a)*1700);p.lineTo(540+Math.cos(a+.17)*1700,760+Math.sin(a+.17)*1700);fs(p,i%2?'#672F98':'#4E2476',0)}circ(540,760,70,MID);ring(540,760,70,VI,10);
 const X={L:290,R:790},Y=1330;for(const e of['L','R']){const cs=cues.filter(c=>c.e==e||c.e=='B'),q=bump(cs,k,.14,.42);ring(X[e],Y-60,225,IV,8,.25);hand(X[e],Y,.95,e=='L'?-1:1,q,{skin:SK[3],r:(e=='L'?-.08:.08),cuff:OR});if(since(cs,k)<.8)burst(X[e],Y-40,since(cs,k)*1.4,e=='L'?CO:VI,190,11)}
 for(let i=cues.length-1;i>=0;i--){const c=cues[i],d=c.b-k;if(d<=0||d>3.4)continue;const z=1/(1+d*1.7);for(const e of c.e=='B'?['L','R']:[c.e])orb(mix(540,X[e],z),mix(760,Y-60,z)-Math.sin(z*Math.PI)*120,14+74*z,e=='L'?CO:VI)}
 caps(k,[[0,8,'CLOSE YOUR HAND|TO CATCH IT'],[8,12,'OPEN UP AGAIN'],[12,16,'BOTH HANDS'],[16,24,'QUICK HANDS'],[24,28,'BOTH!'],[28,32,'DOUBLES'],[32,40,'LAST ROUND'],[40,44,'CATCH THEM ALL'],[44,50,'HOW MANY|DID YOU DROP?']],IV,PU)}})}

{ // 10 one finger per lane
const N=[0,3,5,7,10];const mel=[[0,1],[1,2],[2,3],[3,4],[4,4],[5,3],[6,2],[7,1],[8,0],[9,2],[10,1],[11,3],[12,0],[13,4],[14,0],[15,4],[16,1],[16.5,2],[17,3],[18,1],[18.5,2],[19,3],[20,4],[21,3],[22,2],[23,0],[24,0],[24.5,1],[25,2],[25.5,3],[26,4],[27,0],[28,4],[28.5,3],[29,2],[29.5,1],[30,0],[31,4],[32,0],[32,4]];const cues=mel.map(([b,f])=>({b:b+4,f,s:'note',m:N[f]+(b>=16?0:0),v:1.3}));const C=[CO,OR,IV,VI,LV];
video({n:10,slug:'five-fingers',bpm:92,beats:42,style:'lofi',key:60,levels:[[0,2],[20,3],[38,2]],cues,draw(k){fill(NI);const F=[[178,1300],[345,1085],[500,1050],[655,1075],[810,1125]];for(let i=0;i<5;i++){const lit=hit(cues.filter(c=>c.f==i),k,3);g.fillStyle=C[i];g.globalAlpha=.1+.28*lit;g.fillRect(F[i][0]-66,520,132,F[i][1]-520);g.globalAlpha=1;line([[F[i][0]-66,520],[F[i][0]-66,1050]],3,'rgba(245,240,232,.18)')}waves(1920,.8,k);
 const cu=[0,1,2,3,4].map(i=>bump(cues.filter(c=>c.f==i),k,.12,.35));const Lm=(f,b)=>{const d=cu[f]*34;limb([[b[0],b[1]],[F[f][0],F[f][1]+50+d]],84,SK[1]);circ(F[f][0],F[f][1]+36+d,27,C[f],6,MID,32)};limb([[500,1600],[500,2000]],270,SK[1]);Lm(0,[380,1560]);Lm(1,[395,1400]);Lm(2,[505,1390]);Lm(3,[610,1400]);Lm(4,[700,1450]);box(330,1370,420,360,120,SK[1]);line([[340,1480],[352,1600],[400,1700]],8,MID);line([[744,1480],[735,1610],[690,1705]],8,MID);
 for(const c of cues){const d=c.b-k,y=F[c.f][1]-20-d*170;if(d<0||y<470)continue;g.globalAlpha=cl((y-470)/90);box(F[c.f][0]-54,y-34,108,62,24,C[c.f],8);g.globalAlpha=1}for(const c of cues)if(k-c.b>=0&&k-c.b<.7)burst(F[c.f][0],F[c.f][1]+20,(k-c.b)*1.45,C[c.f],62,7);
 caps(k,[[0,8,'TAP EACH FINGER|ON THE TABLE'],[8,12,'THUMB = ORANGE'],[12,20,'YOU\u2019RE PLAYING|THE SONG'],[20,28,'TRICKY PART'],[28,36,'ALL FIVE'],[36,42,'NOW TRY YOUR|OTHER HAND']],IV,NI)}})}

{ // 11 first person: lean your head to get through the gates
const G=[[8,'L'],[12,'R'],[16,'L'],[20,'D'],[24,'R'],[28,'L'],[32,'D'],[34,'R'],[36,'L'],[38,'R'],[40,'D'],[42,'L'],[44,'R'],[46,'D'],[48,'L'],[50,'R'],[52,'L'],[54,'R']];const cues=[...G.map(([b,t])=>({b,t,s:'whoosh+step',v:1.1})),...Q(range(0,56),{s:'tick',v:.3,x:1})],gc=cues.filter(c=>!c.x);
video({n:11,slug:'dodge',bpm:150,beats:62,style:'dnb',key:55,levels:[[0,1],[8,2],[16,3],[56,1]],cues,draw(k){let lean=0,duck=0;for(const c of gc){const w=ss(-1.3,-.35,k-c.b)*(1-ss(.35,1.1,k-c.b));if(c.t=='L')lean-=w;if(c.t=='R')lean+=w;if(c.t=='D')duck+=w}lean=cl(lean,-1,1);duck=cl(duck);g.translate(540,1100);g.rotate(-lean*.13);g.translate(-540,-1100+(1-duck)*0-duck*-120+Math.abs(Math.sin(k*Math.PI))*-10);
 const cx=-lean*330;fill(MID);waves(RY+6,1,k,{side:1.3,punch:hit(cues,k)});road(k*1.6,PU,VI,cx);
 for(let i=gc.length-1;i>=0;i--){const c=gc[i],Z=.62+(c.b-k)*1.05;if(Z<.42||Z>9)continue;g.globalAlpha=cl((9-Z)/2);const q=(x,y)=>[540+(x+cx)/Z,RY+(RA-y)/Z];const wall=(x0,x1,y0,y1,col)=>{const p=new Path2D();for(const a of[[x0,y0],[x1,y0],[x1,y1],[x0,y1]])p.lineTo(...q(...a));p.closePath();fs(p,col,cl(9/Z,3,16))};const col=c.t=='D'?OR:c.t=='L'?CO:VI;
  if(c.t=='D')wall(-1100,1100,430,900,col);else wall(c.t=='L'?-60:-1100,c.t=='L'?1100:60,0,900,col);const[ax,ay]=q(c.t=='D'?0:c.t=='L'?480:-480,c.t=='D'?640:470);arrow(ax,ay,1.9/Z,c.t=='D'?Math.PI/2:c.t=='L'?Math.PI:0,IV,8);g.globalAlpha=1}
 g.setTransform(1,0,0,1,0,0);const n=next(gc,k),d=n?n.b-k:9;const w=n&&d<2.6&&k>6?({L:'LEAN LEFT',R:'LEAN RIGHT',D:'DUCK!'})[n.t]:null;if(w&&k<55)txt(w,540,392,130,IV,{out:MID,pop:1+.2*Math.exp(-(2.6-d)*6)});caps(k,[[0,5.4,'MOVE YOUR HEAD|TO DODGE'],[55.5,62,'DID YOU|GET HIT?']],IV,MID)}})}

{ // 12 copy the face
const F=[{mouth:'smile'},{mouth:'o',bL:1,bR:1,eL:1.25,eR:1.25},{mouth:'kiss',eL:0,eR:0},{mouth:'teeth',ang:.45,bL:-.5,bR:-.5,eL:.75,eR:.75},{mouth:'tongue',eL:1.1,eR:0},{mouth:'big',eL:0,eR:0,bL:.6,bR:.6},{mouth:'frown',ang:-.35,ly:.6},{mouth:'flat',lx:1,bL:.9,bR:-.3}];const S=[[0,0],[4,1],[8,2],[12,3],[16,4],[18,5],[20,6],[22,7],[24,1],[26,3],[28,2],[30,4],[32,5],[33,6],[34,5],[35,6],[36,1],[37,3],[38,1],[39,3],[40,4]];const cues=S.map(([b,f],i)=>({b,f,s:'pop+snap',m:[0,3,5,7,10][i%5]}));
video({n:12,slug:'copy-the-face',bpm:116,beats:46,style:'house',key:57,mot:3,levels:[[0,2],[16,3],[40,1]],cues,draw(k){const c=prev(cues,k),i=cues.indexOf(c),n=next(cues,k);fill([IV][0]);const col=[CO,VI,OR,MA];circ(540,1120,470,col[i%4]);const u=since(cues,k);if(u<.5)circ(540,1120,470*back(u*2),col[i%4]);waves(1920,.55,k,{punch:hit(cues,k)});const sq=.12*Math.exp(-u*6)*Math.cos(u*14);at(540,1150,[1+sq,1-sq],0,()=>face(0,0,1.02,{skin:SK[1],hair:'afro',hc:PU,iris:PL,...F[c.f],r:(c.f==7?.08:0)}));
 if(n&&k>4){at(850,700,.94,0,()=>{circ(0,0,128,IV,9);face(0,12,.29,{skin:SK[1],hair:'afro',hc:PU,iris:PL,...F[n.f]});box(-70,102,140,54,27,MID);txt('NEXT',0,142,34,IV)})}
 caps(k,[[0,4,'COPY MY FACE|ON THE BEAT'],[4,8,'SHOCKED'],[8,12,'KISS'],[12,16,'ANGRY'],[16,24,'TWICE AS FAST'],[24,32,'STILL GOOD?'],[32,36,'HAPPY SAD|HAPPY SAD'],[36,40,'WOW GRR|WOW GRR'],[40,46,'WHO SAW|YOU DO THAT?']],MID,IV)}})}

{ // 13 tilt the phone to keep the road level
const A=[[0,0],[7,0],[8.6,-16],[11,-16],[12.6,16],[15,16],[16.6,-30],[19,-30],[20.6,30],[23,30],[24.4,-20],[25.6,20],[26.8,-20],[28,20],[30,0],[31,0],[33,90],[37,90],[40,0],[48,0]],cues=[...Q(range(0,44),(i,b)=>({s:'step',v:.55})),...Q([7,11,15,19,23.2,24.4,25.6,26.8],{s:'whoosh',v:.8}),{b:31,s:'rise'},{b:37,s:'whoosh'}];
video({n:13,slug:'tilt-the-phone',bpm:116,beats:48,style:'synth',key:59,mot:2,levels:[[0,2],[8,3],[31,1],[33,3],[44,1]],cues,draw(k){const a=rad(keys(k,A));g.translate(540,1080);g.rotate(a);const z=1+.1*Math.abs(Math.sin(a));g.scale(z,z);g.translate(-540,-1080);fill(CO);circ(540,900,330,OR);waves(1100,.55,k,{side:.7,ext:900,punch:hit(cues,k)});g.fillStyle=MID;g.fillRect(-W,1330,3*W,H*2);g.fillStyle=PL;g.fillRect(-W,1094,3*W,240);for(let i=0;i<9;i++){const x=((i*300-k*210)%2700+2700)%2700-800;box(x,1366,160,18,9,IV)}
 runner(520,1334,1.18,k/2,{skin:SK[0],shirt:IV,short:PU,shoe:VI,band:CO});
 const L=[[0,7,'TILT YOUR PHONE|KEEP HER LEVEL'],[7,15,'TILT IT BACK'],[15,23,'STEEPER'],[23,30,'WOBBLE!'],[30,33,'WAIT...'],[33,38,'SIDEWAYS!'],[38,44,'AND BACK'],[44,48,'DID SHE FALL?']];if(k<7||k>=44)caps(k,L,IV,MID);else for(const[a0,b0,s]of L)if(k>=a0&&k<b0)s.split('|').forEach((q,i,A)=>txt(q,520,1482,96,IV,{max:700}))}})}

{ // 14 heels up when the wave comes
const E=[[4,0],[6,0],[8,0],[10,0],[12,2.4],[16,0],[17,0],[18,0],[19,0],[20,0],[22,2.2],[26,0],[27,0],[28,0],[29,0],[30,3.4],[36,0],[37,0],[38,0],[39,0],[40,2]];const cues=E.map(([b,len])=>({b,len,s:len?'boing+step':'step+pop',m:len?7:0}));
video({n:14,slug:'heels-up',bpm:112,beats:48,style:'jersey',key:57,levels:[[0,1],[8,2],[16,3],[42,1]],cues,draw(k){fill(IV);circ(820,900,150,OR);const u=bump(cues,k,.3,.35);const sf=1500;
 const leg=(x,ac,far)=>{const h=u*.62,ax=x-Math.cos(h)*0-150*Math.cos(h),ay=1400-74-Math.sin(h)*190+(1-Math.cos(h))*40;limb([[ax-10,ay-10],[ax+30,ay-430],[ax-10,ay-900]],112,far?'#7a4b30':SK[0]);limb([[ax+30,ay-400],[ax-10,ay-900]],138,far?DP:PU);at(ax,ay,1.45,h*.95,()=>shoeSide(0,0,1,0,ac))};
 g.fillStyle=PL;box(500,1462,900,700,30,PL,10);box(500,1462,900,46,20,VI,10);
 leg(560,VI,true);leg(640,CO,false);
 // lava rises in the gap under the heels
 g.save();g.beginPath();g.rect(0,560,496,1500);g.clip();waves(1920,.62+u*.72,k*2,{side:.35});for(let i=0;i<5;i++){const q=(k*.5+i*.2)%1;circ(70+i*88,1560-u*140-q*160,16*(1-q),CO,5)}g.restore();line([[500,1480],[500,1920]],10,MID);
 g.fillStyle=OR;g.fillRect(0,0,W,540);line([[0,540],[W,540]],12,MID);const n=next(cues,k);if(n&&n.b-k<1.2&&u<.5)arrow(250,1190-(1-(n.b-k)/1.2)*70,1,-Math.PI/2,CO);
 caps(k,[[0,8,'STAND UP|HEELS UP!'],[8,12,'UP. DOWN.'],[12,15.5,'HOLD IT'],[15.5,21.5,'FASTER'],[21.5,25.5,'HOLD IT'],[25.5,29.8,'UP UP UP UP'],[29.8,35.5,'HOLD...|HOLD...'],[35.5,40,'LAST FOUR'],[40,43,'AND HOLD'],[43,48,'CALVES|ON FIRE?']],MID,OR)}})}

{ // 15 breathe
const cues=[...[0,10,20].flatMap(b=>[{b,s:'bell',m:0,v:.7},{b:b+4,s:'bell',m:7,v:.5}])];
video({n:15,slug:'breathe',bpm:60,beats:31,loop:1,style:'calm',key:53,levels:[[0,3]],cues,draw(k){fill(DP);const t=k%10,c=k<30?(t<4?ss(0,4,t):1-ss(4,10,t)):0,C=[PU,LV,MA,CO,OR,IV];waves(1920,.8+.25*c,k,{sp:.4});for(let i=0;i<6;i++){const R0=(150+c*330)*(1-i*.13);const p=new Path2D();for(let a=0;a<=90;a++){const q=a/90*TAU,r=R0*(1+.05*Math.sin(q*3+k*.5+i*.8)+.03*Math.sin(q*5-k*.7+i));p.lineTo(540+Math.cos(q)*r,1030+Math.sin(q)*r)}p.closePath();fs(p,C[i],0)}
 const left=t<4?4-t:10-t;if(k<30)txt(String(Math.max(1,Math.ceil(left-1e-6))),540,1068,120,MID);line([[540-300,1500],[540+300,1500]],16,'rgba(245,240,232,.25)');if(k<30)line([[240,1500],[240+600*cl(k/30),1500]],16,IV);
 const w=k<3?null:t<4?'BREATHE IN':'BREATHE OUT';if(k<3)caps(0,[[0,9,'BREATHE WITH|THE SHAPE']],IV);else if(k<28)txt(w,540,392,116,IV);else caps(0,[[0,9,'SAVE THIS FOR|AFTER YOUR RUN']],IV)}})}

{ // 16 hum the ribbon
const M=[[4,8,0],[8,12,5],[12,14,7],[14,16,5],[16,20,3],[20,22,7],[22,24,10],[24,28,12],[28,30,10],[30,32,7],[32,36,5],[36,40,0]];const cues=M.map(([b,e,m])=>({b,s:'bell',m,v:.35}));const Y=m=>1330-m*46,yt=k=>{let y=Y(0);for(const[a,e,m]of M)y=mix(y,Y(m),ss(a-.35,a+.1,k));return y};
video({n:16,slug:'hum',bpm:92,beats:44,style:'lofi',key:55,mot:1,mv:.8,levels:[[0,2],[4,2],[16,3],[40,2]],hum:M,cues,draw(k){fill(MA);waves(1920,1,k);const X=330,pps=150;const C=[PU,LV,VI,OR,CO];for(let i=0;i<5;i++){const p=[];for(let x=-40;x<=1140;x+=14)p.push([x,yt(k+(x-X)/pps)+(i-2)*30+Math.sin(x*.012+i+k)*5]);line(p,33,C[i])}const top=[],bot=[];for(let x=-40;x<=1140;x+=14){const y=yt(k+(x-X)/pps),w=Math.sin(x*.012+k)*5;top.push([x,y-78+w]);bot.push([x,y+78+w])}line(top,8,MID);line(bot,8,MID);
 const on=M.some(([a,e])=>k>=a&&k<e);if(on)for(let i=0;i<4;i++){const q=(k*1.2+i/4)%1;ring(X,yt(k),120+q*170,IV,9,1-q)}face(X,yt(k),.4,{skin:SK[3],hair:'cap',hc:PL,mouth:'hum',eL:on?0:1,eR:on?0:1,lx:.8});
 caps(k,[[0,5,'HUM THIS|WITH ME'],[5,16,'MMMM...'],[16,20,'AND DOWN'],[20,28,'GOING UP!'],[28,36,'ALMOST DONE'],[36,40,'LAST NOTE'],[40,44,'YOU KNOW|THE TUNE NOW']],IV,MA)}})}

{ // 17 listen, then clap it back
const Rr=[[0,1,2,3],[0,1,2,2.5,3],[0,.5,1,2,3],[0,.5,1.5,2,3],[0,.75,1.5,2,2.5,3]],cues=[];Rr.forEach((r,i)=>{for(const o of r)cues.push({b:4+i*8+o,who:0,i,s:'wood+clap'});for(const o of r)cues.push({b:8+i*8+o,who:1,i,s:'tick',v:.45})});
video({n:17,slug:'clap-back',bpm:104,beats:48,style:'funk',key:57,mv:.55,levels:[[0,3],[4,2],[44,3]],cues,draw(k){const i=cl(Math.floor((k-4)/8),0,4),t=k-4-i*8,you=k>=4&&t>=4&&k<44;fill(you?CO:PL);waves(1920,.6,k,{punch:hit(cues,k)});const r=Rr[i];
 for(const[y,w]of[[760,0],[1170,1]]){const act=k>=4&&(w?you:!you);g.globalAlpha=act?1:.45;box(70,y-150,940,300,60,act?IV:'rgba(245,240,232,.55)',10);txt(w?'YOU':'ME',125,y-78,46,MID,{al:'left'});for(const o of r){const x=190+o*230,b=(w?8:4)+i*8+o,done=k>=4&&k>=b,pop=done?1+.5*Math.exp(-(k-b)*7):1;circ(x,y+30,48*pop,done?(w?CO:VI):null,9)}if(act){const x=190+cl(w?t-4:t,0,4)*230;line([[x,y-50],[x,y+115]],8,MID)}g.globalAlpha=1}
 const c=bump(cues.filter(q=>!q.who||1),k,.15,.25);for(const m of[1,-1])hand(515-m*(150-c*95),1445,.44,-m,0,{skin:you?SK[1]:SK[2],r:m*-.2*c,cuff:you?PU:OR});
 caps(k,[[0,4,'LISTEN, THEN|CLAP IT BACK']],IV,PL);if(k>=4&&k<44)txt(you?'YOUR TURN':'LISTEN',540,392,132,IV,{out:you?CO:PL,pop:1+.2*Math.exp(-(t%4)*7)});caps(k,[[44,48,'HOW MANY OUT|OF FIVE?']],IV,PL)}})}

{ // 18 two players, one phone
const S=[[4,0],[5,1],[6,0],[7,1],[8,0],[9,0],[10,1],[11,1],[12,2],[14,2],[16,0],[16.5,0],[17,1],[17.5,1],[18,0],[18.5,0],[19,1],[19.5,1],[20,0],[21,1],[22,0],[22.5,1],[23,2],...range(24,32,.5).map((b,i)=>[b,i%2]),[32,2],[34,0],[34.5,1],[35,0],[35.5,1],[36,2],[37,2],[38,2],[39,2],[40,2]];const cues=S.map(([b,f])=>({b,f,s:'step+pop',m:f==1?7:f==2?12:0,p:f==0?-.6:f==1?.6:0}));
video({n:18,slug:'you-and-a-friend',bpm:95,beats:46,style:'breakbeat',src:24,key:52,mv:.95,levels:[[0,1],[4,3],[42,1]],cues,draw(k){for(const f of[0,1]){g.save();g.beginPath();f?g.rect(540,0,540,H):g.rect(0,0,540,H);g.clip();fill(f?PU:CO);const x=f?760:290,my=cues.filter(c=>c.f==f||c.f==2),h=hit(my,k,4);waves(1920,.8+.12*h,k+f*9);
  for(const c of my){const d=c.b-k;if(d<0||d>2.4)continue;const R0=150+d*190;ring(x,1150,R0,c.f==2?IV:f?VI:MID,20,cl(2.4-d))}circ(x,1150,150*(1+.1*h),f?VI:OR,12);at(x,1150,1+.12*h,0,()=>shoeTop(0,0,.62,f?-1:1,f?VI:CO));if(since(my,k)<.8)burst(x,1150,since(my,k)*1.3,IV,170,12);txt(f?'FRIEND':'YOU',x,1450,72,IV,{out:MID});g.restore()}line([[540,560],[540,1920]],12,MID);
 const col=IV;g.fillStyle=MID;g.fillRect(0,0,W,540);caps(k,[[0,4,'2 PLAYERS|TAP THE TABLE'],[4,8,'NOT THE SCREEN'],[8,12,'TAKE TURNS'],[12,16,'TOGETHER!'],[16,20,'TWO EACH'],[20,24,'STAY TOGETHER'],[24,32,'FAST SWAPS'],[32,36,'WHO\u2019S LATE?'],[36,41,'TOGETHER!'],[41,46,'SEND IT TO|YOUR PARTNER']],col)}})}
