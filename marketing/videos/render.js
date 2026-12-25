// node render.js spec | stills <n> k,k,.. <dir> | frames <n> <from> <to> <fps> <dir>
const fs=require('fs'),path=require('path');const src=['lib.js','scenes-body.js','scenes-social.js'].filter(f=>fs.existsSync(path.join(__dirname,f))).map(f=>fs.readFileSync(path.join(__dirname,f),'utf8')).join('\n');
(async()=>{const[mode,...a]=process.argv.slice(2);
if(mode=='spec'){global.Path2D=class{};const V=new Function(src.replace("if(typeof module!='undefined')module.exports={V};",'')+'\nreturn V')();for(const v of V)fs.writeFileSync(path.join(a[0],String(v.n).padStart(2,'0')+'.json'),JSON.stringify(v));console.log(V.map(v=>[v.n,v.slug,(v.beats*60/v.bpm).toFixed(1)].join(':')).join(' '));return}
const{chromium}=require('playwright');const br=await chromium.launch(),p=await br.newPage();p.on('pageerror',e=>console.log('ERR',e.message));const font=f=>'data:font/ttf;base64,'+fs.readFileSync(path.join(__dirname,'../../assets/fonts',f)).toString('base64');
await p.setContent(`<style>@font-face{font-family:S;font-weight:800;src:url(${font('Sora-ExtraBold.ttf')})}</style><canvas id=c width=1080 height=1920></canvas>`);await p.addScriptTag({content:src+"\ng=document.getElementById('c').getContext('2d',{willReadFrequently:true});"});await p.evaluate(()=>document.fonts.load('800 100px S'));
const one=async(n,k,f,q=.93)=>{const d=await p.evaluate(([n,k,q])=>{drawVideo(V.find(v=>v.n==n),k);return document.getElementById('c').toDataURL('image/jpeg',q)},[n,k,q]);fs.writeFileSync(f,Buffer.from(d.split(',')[1],'base64'))};
if(mode=='stills'){for(const job of a[0].split(';')){const[n,ks]=job.split(':');for(const[i,k]of ks.split(',').entries())await one(+n,+k,`${a[1]}/s${n.padStart(2,'0')}_${i}.jpg`)}}
else{const[n,x,y,fps,dir]=a;const bpm=await p.evaluate(n=>V.find(v=>v.n==n).bpm,+n);for(let i=+x;i<+y;i++)await one(+n,i/+fps*bpm/60,`${dir}/${String(i).padStart(5,'0')}.jpg`)}
await br.close()})().catch(e=>{console.log('FAIL',e.message);process.exit(1)});
