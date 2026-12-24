const key=new URLSearchParams(location.search).get('k');
export async function api(p,b){let r;try{r=await fetch('/api/'+p,{method:'POST',headers:{'X-Key':key},body:JSON.stringify(b||{})})}
 catch{throw Error('Aplikasi sudah berhenti. Tutup jendela ini, lalu buka lagi "Star Care.bat".')}
 const j=await r.json();if(!r.ok)throw Error(j.error);return j}
export const fmt=n=>{const u=['B','KB','MB','GB','TB'];let i=0;while(n>=1024&&i<4){n/=1024;i++}return n.toLocaleString('id-ID',{maximumFractionDigits:i>2?1:0})+' '+u[i]};
export const num=n=>(n||0).toLocaleString('id-ID');
export const HEX={ok:'#5cc27a',warn:'#f39a45',bad:'#ee6470'};
export const split=p=>{const i=Math.max(p.lastIndexOf('\\'),p.lastIndexOf('/'));return [p.slice(i+1),p.slice(0,i)]};
// Folder aset proyek render (D5 Render menyimpan salinan material di asset\um\<kode>)
export const isAsset=p=>/[\\/]asset[\\/]um[\\/]/i.test(p);
export const KINDS={video:['Video','#a9b1f7'],gambar:['Gambar','#9adccb'],desain:['Desain & 3D','#f2b3d0'],arsip:['Arsip & installer','#f8cf9c'],lain:['Lainnya','#cdd2e2'],sistem:['Sistem & aplikasi','#a5b3cc']};
const EXT={video:'mp4 mov mkv avi webm wmv m4v mxf',gambar:'jpg jpeg png tif tiff exr hdr psd psb webp heic raw cr2 bmp tga',desain:'skp skb layout max blend 3ds fbx obj dwg dxf rvt c4d vrscene vrmesh lsf ls12 tm ai indd aep prproj',arsip:'zip rar 7z iso exe msi tar gz img'};
export const kind=f=>{if(f.Protected)return'sistem';const e=f.Path.split('.').pop().toLowerCase();return Object.keys(EXT).find(k=>EXT[k].split(' ').includes(e))||'lain'};
export function analyse(d){const b=d.battery,ram=d.ramTotal?100*(1-d.ramFree/d.ramTotal):0,bh=b&&b.design?Math.min(100,100*b.full/b.design):0;
 const dl=x=>{const f=x.size?100*x.free/x.size:100;return f<10?'bad':f<20?'warn':'ok'},n=[];
 const sick=d.physical.filter(p=>p.health&&!/^(healthy|unknown)$/i.test(p.health));
 sick.forEach(p=>n.push(['bad',`Disk ${p.name} bermasalah`,`Status: ${p.health}. Segera cadangkan data penting.`]));
 d.drives.filter(x=>dl(x)!='ok').forEach(x=>n.push([dl(x),`Disk ${x.id} hampir penuh`,`Tersisa ${fmt(x.free)}.`]));
 if(d.antivirus===false)n.push(['bad','Antivirus tidak aktif','Periksa di Windows Security.']);
 if(bh&&bh<80)n.push([bh<50?'bad':'warn','Baterai mulai menurun',`Kapasitas tinggal ${Math.round(bh)}% dari kondisi baru.`]);
 if(ram>85)n.push(['warn','Memori hampir penuh','Tutup aplikasi yang tidak dipakai.']);
 if(d.uptimeHours>168)n.push(['warn',`${Math.floor(d.uptimeHours/24)} hari belum di-restart`,'Restart bisa membuatnya lebih ringan.']);
 n.sort((x,y)=>(y[0]=='bad')-(x[0]=='bad'));const ls=d.drives.map(dl);
 // Skor 0-100: tiap bagian punya bobot; bagian yang tidak terbaca tidak ikut dihitung
 const minFree=Math.min(...d.drives.map(x=>x.size?100*x.free/x.size:100),100),known=d.physical.filter(p=>p.health&&!/^unknown$/i.test(p.health));
 const parts=[[30,bh||null,'Baterai'],[25,known.length?(sick.length?0:100):null,'Kondisi disk'],[25,Math.min(100,minFree*5),'Ruang disk'],[10,Math.max(0,Math.min(100,(95-ram)*4)),'Memori'],[10,d.antivirus==null?null:d.antivirus?100:0,'Antivirus']].filter(p=>p[1]!=null);
 let score=Math.round(parts.reduce((s,p)=>s+p[0]*p[1],0)/parts.reduce((s,p)=>s+p[0],0));if(sick.length)score=Math.min(score,35);
 const state=score<60||sick.length?'bad':score<80||n.some(x=>x[0]=='bad')?'warn':'ok';
 return{score,state,parts,ram,bh,dl,notes:n,lv:{bat:bh?(bh<50?'bad':bh<80?'warn':'ok'):'ok',ram:ram>85?'warn':'ok',cpu:d.load>90?'warn':'ok',ssd:sick.length||ls.includes('bad')?'bad':ls.includes('warn')?'warn':'ok'}}}
