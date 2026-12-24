import {useState,useEffect,useMemo} from 'react';
import {motion} from 'motion/react';
import {AreaChart,Area,YAxis,CartesianGrid,ResponsiveContainer,Tooltip} from 'recharts';
import {ArrowUpRight,RefreshCw,TriangleAlert,CircleCheck,ShieldCheck,ShieldAlert,Clock,BatteryCharging,BatteryMedium,ScanSearch} from 'lucide-react';
import {Btn,Panel} from './ui';
import {api,fmt,num,HEX,analyse} from './lib';
import Hero from './Hero';
// Warna kartu mengikuti status: hijau aman, oranye perlu perhatian, merah masalah
const MESH={ok:'radial-gradient(90% 80% at 12% 10%,#b5e3b4 0,transparent 100%),radial-gradient(80% 90% at 95% 95%,#dff0c4 0,transparent 100%),#e3f3e0',
 warn:'radial-gradient(85% 80% at 30% 35%,#ffbd85 0,transparent 100%),radial-gradient(80% 80% at 95% 5%,#fbe7a6 0,transparent 100%),#ffe6d3',
 bad:'radial-gradient(85% 85% at 25% 30%,#ffa99f 0,transparent 100%),radial-gradient(80% 80% at 95% 95%,#ffd3b8 0,transparent 100%),#ffe0dc',
 biru:'radial-gradient(85% 85% at 85% 15%,#cbd9ff 0,transparent 100%),radial-gradient(70% 70% at 10% 95%,#e8defb 0,transparent 100%),#f1f4fc'};
const WORD={ok:'Normal',warn:'Perlu perhatian',bad:'Bermasalah'};
const STATE={ok:'Laptopmu sehat.',warn:'Laptopmu perlu perhatian.',bad:'Peringatan: laptopmu tidak sehat.'};
const Card=({t,v,u,mesh,go,foot,children})=>{const T=go?'button':'div';return <T onClick={go} className="glass group flex h-[200px] min-w-0 flex-col rounded-[22px] p-4.5 text-left" style={mesh?{background:MESH[mesh]}:undefined}>
 <div className="flex w-full items-center justify-between gap-2 text-sm font-medium"><span className="truncate">{t}</span>{go&&<ArrowUpRight size={18} strokeWidth={1.6} className="shrink-0 transition-transform group-hover:-translate-y-0.5 group-hover:translate-x-0.5"/>}</div>
 <div className="mt-1.5 text-[34px] font-semibold leading-none tracking-[-.04em] tabular-nums">{v}</div><div className="mt-1.5 text-[13px] text-ink/70">{u}</div>
 <div className="mt-auto w-full">{children}</div><div className="mt-2.5 flex w-full justify-between gap-2 whitespace-nowrap text-[13px] text-ink/80">{foot}</div></T>};
const Ticks=({v,c='#17181d'})=><div className="flex h-9 items-end gap-[3px]">{[...Array(28)].map((_,i)=>{const on=i/28*100<v;return <motion.i key={i} className="flex-1 rounded-full" style={{background:on?c:'#17181d1f'}} initial={{height:4}} animate={{height:on?34:16}} transition={{duration:.45,delay:i*.014}}/>})}</div>;
const Gauge=({v})=><svg viewBox="0 0 160 50" className="h-12 w-full" aria-hidden="true">{[...Array(33)].map((_,i)=>{const a=Math.PI*(1-i/32),on=i/32*100<=v,r=on?37:41;return <motion.line key={i} x1={80+74*Math.cos(a)} x2={80+(r+20)*Math.cos(a)} y1={48-46*Math.sin(a)} y2={48-r*.86*Math.sin(a)} stroke="#17181d" strokeWidth={on?2.6:1.4} strokeLinecap="round" initial={{opacity:0}} animate={{opacity:on?.9:.25}} transition={{delay:i*.02}}/>})}</svg>;
const Tip=({active,payload})=>active&&payload?.length?<div className="glass rounded-xl bg-white/90! px-3 py-2 text-[13px]">Prosesor {payload[0].payload.cpu}%<br/>Memori {payload[0].payload.ram}%</div>:null;
export default function Home({d,go,reload}){
 const base=useMemo(()=>analyse(d),[d]);
 const b=d.battery,[hist,setHist]=useState([]),[junk,setJunk]=useState(null);
 useEffect(()=>{let on=true;(async()=>{try{await api('live')}catch{}
   let n=0;while(on){await new Promise(r=>setTimeout(r,1500));if(!on)break;if(document.hidden)continue;try{const x=await api('live');if(on)setHist(h=>[...h.slice(-39),x])}catch{break}
    if(++n==2)api('junk').then(j=>on&&setJunk(j.items),()=>{})}})();return()=>{on=false}},[]);
 const now=hist.at(-1),a=analyse(now?{...d,load:now.cpu,ramFree:d.ramTotal*(1-now.ram/100)}:d),cpu=now?now.cpu:d.load,ram=now?now.ram:Math.round(a.ram),lc=a.lv.cpu,lr=a.lv.ram;
 const used=x=>x.size?100*(1-x.free/x.size):0,full=[...d.drives].sort((x,y)=>used(y)-used(x))[0],jt=junk?.reduce((s,i)=>s+i.bytes,0),up=d.uptimeHours<48?Math.round(d.uptimeHours)+' jam':Math.floor(d.uptimeHours/24)+' hari';
 const marks=[{k:'cpu',t:'Prosesor',v:cpu+'%',lv:lc},full&&{k:'ssd',t:`Disk ${full.id} terisi`,v:Math.round(used(full))+'%',lv:a.dl(full),w:a.dl(full)=='ok'?'Lega':'Hampir penuh',go:()=>go('besar')},b&&{k:'bat',t:a.bh?'Kesehatan baterai':'Isi baterai',v:Math.round(a.bh||b.percent)+'%',lv:a.lv.bat},{k:'ram',t:'Memori',v:ram+'%',lv:lr}].filter(Boolean);
 const J=jt!=null&&fmt(jt).split(' ');
 return <div className="grid gap-4 xl:grid-cols-[minmax(0,1fr)_minmax(0,1.12fr)]">
 <section className="flex min-w-0 flex-col">
  <h1 className="pl-2 pt-1 text-[38px] leading-[1.05] tracking-[-.04em]"><span className="text-ink/60">Halo,</span><br/><b className="font-semibold!">{d.user||'selamat datang'}.</b></h1>{base.state=='ok'?<p className="mt-1.5 flex items-center gap-2 pl-2 text-ok"><CircleCheck size={18}/>{STATE.ok}</p>:
   <motion.div role="alert" initial={{opacity:0,y:-10}} animate={{opacity:1,y:0}} transition={{delay:.7}} className="glass mt-3 flex items-center gap-3 rounded-2xl px-4 py-2.5" style={{background:MESH[base.state]}}><TriangleAlert size={22} strokeWidth={1.8} className="shrink-0"/><div className="min-w-0 text-sm"><div className="font-semibold">{STATE[base.state]}</div><div className="text-ink/75">{base.notes[0]?`${base.notes[0][1]}. ${base.notes[0][2]}`:'Skor turun dari beberapa bagian sekaligus.'}</div></div></motion.div>}
  <div className="my-auto"><Hero marks={marks} words={WORD} a={base}/></div>
  <div className="glass mt-3 grid grid-cols-3 divide-x divide-line rounded-[22px] py-4">{[[Clock,up,'Sejak restart'],[b?.plugged?BatteryCharging:BatteryMedium,b?b.percent+'%':'-',b?(b.plugged?'Isi, sedang dicas':'Isi baterai'):'Tanpa baterai'],[d.antivirus===false?ShieldAlert:ShieldCheck,d.antivirus==null?'-':d.antivirus?'Aktif':'Mati','Antivirus']].map(([I,v,t])=><div key={t} className="px-5"><div className="text-2xl font-semibold tracking-tight tabular-nums">{v}</div><div className="mt-0.5 flex items-center gap-1.5 text-[13px] text-mute"><I size={15} strokeWidth={1.7}/>{t}</div></div>)}</div>
 </section>
 <section className="min-w-0">
  <div className="mb-4 flex items-center justify-end gap-4 text-sm text-mute"><span className="truncate">{[d.model,d.os.replace('Microsoft ','')].filter(Boolean).join(', ')}</span><span className="whitespace-nowrap">{new Date().toLocaleDateString('id-ID',{weekday:'short',day:'numeric',month:'short',year:'numeric'})}</span><Btn icon={RefreshCw} onClick={reload}>Periksa ulang</Btn></div>
  <div className="grid grid-cols-2 gap-3.5 md:grid-cols-3">
   {b&&<Card t="Kesehatan baterai" v={Math.round(a.bh||b.percent)} u={a.bh?'% dari kondisi baru':'% isi baterai'} mesh={a.lv.bat} foot={<><span>{{ok:'Normal',warn:'Menurun',bad:'Lemah'}[a.lv.bat]}</span>{b.cycles>0&&<span>{num(b.cycles)} siklus</span>}</>}><Gauge v={a.bh||b.percent}/></Card>}
   {d.drives.map(x=>{const[v,u]=fmt(x.free).split(' '),p=x.size?100*(1-x.free/x.size):0;return <Card key={x.id} t={`Disk ${x.id} ${x.label}`} v={v} u={`${u} tersisa dari ${fmt(x.size)}`} mesh={a.dl(x)} go={()=>go('besar')} foot={<><span>Terisi</span><span>{Math.round(p)}%</span></>}><Ticks v={p}/></Card>})}
   <Card t="Memori" v={ram} u="% terpakai" mesh={lr=='warn'?'warn':undefined} foot={<><span>{WORD[lr]}</span><span>{fmt(d.ramTotal)}</span></>}><Ticks v={ram} c={lr=='warn'?'#17181d':'#7d9bf3'}/></Card>
   <Card t="Prosesor" v={cpu} u="% beban saat ini" mesh={lc=='warn'?'warn':undefined} foot={<span className="truncate" title={d.cpu}>{d.cpu}</span>}><Ticks v={cpu} c={lc=='warn'?'#17181d':'#5cc27a'}/></Card>
   <Card t="Sampah" v={J?J[0]:'…'} u={J?J[1]+' ditemukan':'Menghitung'} mesh="biru" go={()=>go('sampah')} foot={<><span>Lihat dan bersihkan</span></>}><div className="flex h-3 gap-1 overflow-hidden rounded-full bg-ink/8">{junk&&jt>0&&junk.map((i,n)=>i.bytes>0&&<i key={i.id} title={`${i.name}: ${fmt(i.bytes)}`} style={{flexGrow:i.bytes/jt,flexBasis:3,background:['#7d9bf3','#f39a45','#5cc27a','#c9a6ef','#f2a0b5','#9ccbe8','#b9bdc9'][n]}}/>)}</div></Card>
  </div>
  <div className="mt-3.5 grid gap-3.5 md:grid-cols-[1.1fr_1fr]">
   <Panel className="flex min-w-0 flex-col p-5!"><div className="flex items-baseline justify-between"><h2 className="font-medium">Aktivitas langsung</h2><span className="text-[13px] text-mute">1 menit terakhir</span></div>
    <div className="mt-2 flex gap-5 text-[13px] text-mute">{[['#ee7f8b','Prosesor',cpu],['#7d9bf3','Memori',ram]].map(([c,t,v])=><span key={t} className="flex items-center gap-1.5"><i className="size-2 rounded-full" style={{background:c}}/>{t} <b className="text-ink tabular-nums">{v}%</b></span>)}</div>
    <div className="mt-3 min-h-36 flex-1"><ResponsiveContainer><AreaChart data={hist} margin={{top:6,right:0,left:0,bottom:0}}><defs>{[['g1','#ee7f8b'],['g2','#7d9bf3']].map(([i,c])=><linearGradient key={i} id={i} x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor={c} stopOpacity=".42"/><stop offset="1" stopColor={c} stopOpacity="0"/></linearGradient>)}</defs><CartesianGrid vertical={false} stroke="#17181d12"/><YAxis domain={[0,100]} ticks={[0,50,100]} width={30} axisLine={false} tickLine={false} tick={{fontSize:12,fill:'#5f636e'}}/><Tooltip content={<Tip/>}/><Area type="monotone" dataKey="ram" stroke="#7d9bf3" strokeWidth={2} fill="url(#g2)" isAnimationActive={false}/><Area type="monotone" dataKey="cpu" stroke="#ee7f8b" strokeWidth={2} fill="url(#g1)" isAnimationActive={false}/></AreaChart></ResponsiveContainer></div></Panel>
   <Panel className="flex min-w-0 flex-col p-5!"><h2 className="mb-1 font-medium">Perlu diperhatikan</h2>
    {base.notes.length?<ul>{base.notes.map(([lv,t,s])=><li key={t} className="flex items-center gap-3 py-[5px]"><span className="grid size-8 shrink-0 place-items-center rounded-full" style={{background:HEX[lv]+'2b'}}><TriangleAlert size={17} strokeWidth={1.8} className={lv=='bad'?'text-bad':'text-warn'}/></span><div className="min-w-0"><div className="text-sm font-medium leading-snug">{t}</div><div className="text-[13px] leading-snug text-mute">{s}</div></div></li>)}</ul>
    :<p className="mt-2 flex gap-2 text-ok"><CircleCheck size={20}/>Tidak ada masalah yang terdeteksi.</p>}
    {base.lv.ssd!='ok'&&<Btn pri icon={ScanSearch} className="mt-auto justify-center" onClick={()=>go('besar')}>Cari file besar</Btn>}</Panel></div>
 </section></div>}
