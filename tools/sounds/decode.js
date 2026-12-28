// Decodes audio files with a browser, for build.js. See README.md here.
// Usage: node tools/sounds/decode.js <folder of audio> <existing output folder>
const http=require('http'),fs=require('fs'),path=require('path');
const [src,out]=process.argv.slice(2);
const walk=d=>fs.readdirSync(d,{withFileTypes:true}).flatMap(e=>e.name.startsWith('.')||e.name==='__MACOSX'?[]:e.isDirectory()?walk(path.join(d,e.name)):/\.(wav|ogg|flac|mp3)$/i.test(e.name)?[path.join(d,e.name)]:[]);
const page=`<pre id=o>ready</pre><script>
async function go(filter){const list=await(await fetch('/list')).json();const c=new OfflineAudioContext(1,1,44100);let ok=0,bad=[];
for(let i=0;i<list.length;i++){if(filter&&!new RegExp(filter,'i').test(list[i]))continue;try{const b=await c.decodeAudioData(await(await fetch('/f?i='+i)).arrayBuffer());
const n=b.length,m=new Float32Array(n);for(let k=0;k<b.numberOfChannels;k++){const d=b.getChannelData(k);for(let j=0;j<n;j++)m[j]+=d[j]/b.numberOfChannels}
await fetch('/out?i='+i,{method:'POST',body:m.buffer});ok++}catch(e){bad.push(list[i]+': '+e.message)}}
return o.textContent=JSON.stringify({ok,bad})}</script>`;
http.createServer((q,r)=>{const u=new URL(q.url,'http://x');const list=walk(src);const i=+u.searchParams.get('i');
if(u.pathname==='/list')return r.end(JSON.stringify(list.map(f=>path.relative(src,f))));
if(u.pathname==='/f')return r.end(fs.readFileSync(list[i]));
if(u.pathname==='/out'){const c=[];q.on('data',d=>c.push(d));q.on('end',()=>{const b=Buffer.concat(c);const name=path.relative(src,list[i]).replace(/[\\\/ ]/g,'_').replace(/(\.(mp3|flac|ogg|wav))+$/i,'');fs.writeFileSync(path.join(out,name+'.f32'),b);r.end('ok')});return}
r.setHeader('content-type','text/html');r.end(page)}).listen(24950,'127.0.0.1');
