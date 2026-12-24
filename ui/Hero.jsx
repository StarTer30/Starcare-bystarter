import {useRef,useState,useMemo,useEffect,Component,Suspense} from 'react';
import {Canvas,useFrame,useThree,useLoader} from '@react-three/fiber';
import {OrbitControls,Environment,Lightformer,ContactShadows} from '@react-three/drei';
import {GLTFLoader} from 'three/examples/jsm/loaders/GLTFLoader.js';
import {MeshoptDecoder} from 'three/examples/jsm/libs/meshopt_decoder.module.js';
import * as THREE from 'three';
import {Rotate3d,RotateCcw} from 'lucide-react';
import {HEX} from './lib';
import glb from './lap.glb?inline';
import aoUrl from './ao.webp?inline';
import foto from './laptop.webp?inline';
const still=matchMedia('(prefers-reduced-motion:reduce)').matches;
const HOME=[47,62,76],TGT=[0,7.2,-1];
// Titik komponen di model (satuan cm) dan posisi label di bingkai (persen)
const AT={cpu:[-2.6,1,-5.6],ram:[3.75,1,-2.9],ssd:[-3.2,1,.55],bat:[-8,1,6.9]},LBL={cpu:[0,13],ssd:[0,37],bat:[1,90],ram:[74,90]};
const LOOK={ok:['#d5f2dc','#d9ecfa','#e9e6ff','#17734f','Sehat'],warn:['#ffe3b8','#ffd0a3','#fff0cf','#8a4a00','Perlu perhatian'],bad:['#ff9f98','#ff7f7f','#ffc0a0','#7d0f1a','Tidak sehat']};
function paint(x,a,k,pulse){const W=1280,H=826,[c1,c2,c3,ink,word]=LOOK[a.state],warn=a.state!='ok';
 const g=x.createLinearGradient(0,0,W,H);g.addColorStop(0,c1);g.addColorStop(.55,c2);g.addColorStop(1,c3);x.fillStyle=g;x.fillRect(0,0,W,H);
 const r=x.createRadialGradient(1100,120,0,1100,120,620);r.addColorStop(0,'#ffffffa0');r.addColorStop(1,'#ffffff00');x.fillStyle=r;x.fillRect(0,0,W,H);
 const cx=390,cy=413,R=258;x.lineWidth=40;x.lineCap='round';x.strokeStyle='#ffffff90';x.beginPath();x.arc(cx,cy,R,0,7);x.stroke();
 x.strokeStyle=ink;x.beginPath();x.arc(cx,cy,R,-Math.PI/2,-Math.PI/2+Math.PI*2*a.score/100*k+.001);x.stroke();
 x.fillStyle='#17181d';x.textAlign='center';x.font='600 230px Geist,sans-serif';x.fillText(Math.round(a.score*k),cx,cy+70);x.font='500 44px Geist,sans-serif';x.fillText('dari 100',cx,cy+140);
 x.textAlign='left';const L=730;
 if(warn){x.save();x.translate(L+62,212);x.scale(1+.13*pulse,1+.13*pulse);x.beginPath();x.moveTo(0,-62);x.lineTo(68,56);x.lineTo(-68,56);x.closePath();x.lineJoin='round';x.lineWidth=24;x.strokeStyle=x.fillStyle=ink;x.stroke();x.fill();x.strokeStyle='#fff';x.lineWidth=14;x.beginPath();x.moveTo(0,-26);x.lineTo(0,14);x.stroke();x.beginPath();x.arc(0,40,8,0,7);x.fillStyle='#fff';x.fill();x.restore()}
 x.fillStyle=ink;x.font='600 40px Geist,sans-serif';x.fillText(warn?'PERINGATAN':'KESEHATAN LAPTOP',L,warn?350:330);
 x.fillStyle='#17181d';x.font='600 66px Geist,sans-serif';const ws=word.split(' ');ws.forEach((w,i)=>x.fillText(w,L,(warn?430:412)+i*70));
 let y=(warn?430:412)+ws.length*70;x.font='500 36px Geist,sans-serif';x.fillStyle='#17181dcc';(a.notes.length?a.notes.slice(0,3).map(n=>n[1]):warn?[]:['Tidak ada masalah','yang terdeteksi']).forEach((t,i)=>{while(x.measureText(t).width>500)t=t.slice(0,-2).trimEnd()+'…';x.fillText(t,L,y+i*50)})}
function Model({a}){const inv=useThree(s=>s.invalidate),gltf=useLoader(GLTFLoader,glb,l=>l.setMeshoptDecoder(MeshoptDecoder)),ao=useLoader(THREE.TextureLoader,aoUrl);
 const {ctx,tex}=useMemo(()=>{const c=document.createElement('canvas');c.width=1280;c.height=826;const tex=new THREE.CanvasTexture(c);tex.colorSpace=THREE.SRGBColorSpace;tex.anisotropy=8;tex.flipY=false;return{ctx:c.getContext('2d'),tex}},[]);
 useMemo(()=>{ao.flipY=false;ao.channel=0;ao.anisotropy=4;gltf.scene.traverse(o=>{if(!o.isMesh)return;const m=o.material;if(o.name.startsWith('layar')||m.name=='scr'){o.material=new THREE.MeshBasicMaterial({map:tex,toneMapped:false});o.name='layar';return}
   if(m.name=='alu'){m.metalness=.72;m.color.setRGB(.86,.87,.89)}if(m.name=='alud'){m.metalness=.75;m.color.setRGB(.5,.51,.54)}m.aoMap=ao;m.aoMapIntensity=.95;m.envMapIntensity=1;o.castShadow=o.receiveShadow=true;m.needsUpdate=true})},[gltf]);
 const t=useRef(0);useEffect(()=>{t.current=still?99:0;inv()},[a]);
 useFrame((_,dt)=>{if(t.current>100)return;t.current+=Math.min(dt,.06);const s=t.current,k=1-Math.pow(1-Math.min(1,Math.max(0,s-.3)/1.3),3),run=s<(a.state=='ok'?1.8:9);
  paint(ctx,a,k,run&&s>1.5?Math.abs(Math.sin((s-1.5)*3)):0);tex.needsUpdate=true;if(run)inv();else t.current=101});
 return <primitive object={gltf.scene}/>}
function Rig({ctl}){const{camera,size,invalidate}=useThree(),t=useRef(still?9:0);
 useEffect(()=>{camera.fov=Math.max(25.2,25.2*(1.1*size.height/size.width));camera.updateProjectionMatrix();invalidate()},[size.width,size.height]);
 // Putaran pembuka singkat, berhenti begitu pengguna menggeser
 useFrame((_,dt)=>{const c=ctl.current;if(!c||t.current>=2||c.touched)return;t.current+=Math.min(dt,.05);const k=Math.min(1,t.current/2),off=(1-k)**3*-2.4;c.setAzimuthalAngle(Math.atan2(HOME[0]-TGT[0],HOME[2]-TGT[2])+off);if(k<1)invalidate()});return null}
const v=new THREE.Vector3(),ray=new THREE.Raycaster();
function Track({keys,els}){const scene=useThree(s=>s.scene),lid=useRef();
 useFrame(({camera,size})=>{lid.current??=scene.getObjectByName('layar');if(!lid.current)return;for(const k of keys){const e=els.current[k];if(!e?.g)continue;v.set(...AT[k]);const d=v.distanceTo(camera.position);ray.set(camera.position,v.clone().sub(camera.position).normalize());lid.current.material.side=THREE.DoubleSide;const h=ray.intersectObject(lid.current)[0],hid=h&&h.distance<d-1;v.project(camera);
  const X=(v.x+1)/2*size.width,Y=(1-v.y)/2*size.height,b=e.chip,bx=b.offsetLeft+b.offsetWidth/2,by=b.offsetTop;e.g.style.opacity=hid?0:1;e.c.setAttribute('transform',`translate(${X} ${Y})`);for(const l of e.l){l.setAttribute('x1',X);l.setAttribute('y1',Y);l.setAttribute('x2',bx);l.setAttribute('y2',by)}}});return null}
class Safe extends Component{state={};static getDerivedStateFromError(){return{x:1}}render(){return this.state.x?this.props.fallback:this.props.children}}
export default function Hero({marks,words,a}){const ctl=useRef(),els=useRef({}),box=useRef(),[moved,setMoved]=useState(false);
 const set=(k,p)=>e=>{const o=els.current[k]??={l:[]};if(p=='l0')o.l[0]=e;else if(p=='l1')o.l[1]=e;else o[p]=e;if(!e&&p=='g')delete els.current[k]};
 const spin=(dx,dy)=>{const c=ctl.current;if(!c)return;c.touched=true;setMoved(true);c.setAzimuthalAngle(c.getAzimuthalAngle()+dx);c.setPolarAngle(c.getPolarAngle()+dy)};
 const key=e=>{const m={ArrowLeft:[-.2,0],ArrowRight:[.2,0],ArrowUp:[0,-.12],ArrowDown:[0,.12]}[e.key];if(m){e.preventDefault();spin(...m)}};
 return <div ref={box} className="relative mx-auto aspect-[1.08] w-full max-w-[660px]">
 <Safe fallback={<img src={foto} alt={`Laptop, skor kesehatan ${a.score} dari 100`} className="absolute inset-0 size-full object-contain"/>}>
  <div tabIndex={0} role="img" aria-label={`Model laptop 3D, skor kesehatan ${a.score} dari 100. Tombol panah untuk memutar.`} onKeyDown={key} className="absolute inset-0 cursor-grab rounded-3xl active:cursor-grabbing">
  <Canvas shadows="percentage" frameloop="demand" dpr={[1,2]} camera={{position:HOME,fov:25.2,near:10,far:300}} gl={{antialias:true,alpha:true,toneMapping:THREE.NeutralToneMapping,toneMappingExposure:.95}}>
   <Suspense fallback={null}><Model a={a}/>
   <Environment resolution={512} frames={1} environmentIntensity={1}><color attach="background" args={['#aeb4be']}/><Lightformer form="rect" intensity={3.2} color="#fff6ee" position={[-9,12,3]} scale={[10,10,1]} target={[0,0,0]}/><Lightformer form="rect" intensity={2.4} color="#e8efff" position={[12,6,-3]} scale={[4,10,1]} target={[0,0,0]}/><Lightformer form="rect" intensity={2} position={[0,9,-12]} scale={[14,3,1]} target={[0,0,0]}/><Lightformer form="rect" intensity={1.4} position={[2,3,14]} scale={[12,2.5,1]} target={[0,0,0]}/><Lightformer form="rect" intensity={.25} color="#fff" position={[0,-8,0]} scale={[30,30,1]} target={[0,0,0]}/></Environment>
   <ContactShadows position={[0,-.1,0]} scale={90} resolution={1024} blur={2.4} far={26} opacity={.5} frames={1} color="#20242e"/></Suspense>
   <directionalLight position={[-34,46,16]} intensity={1.5} color="#fff4ea" castShadow shadow-mapSize={[2048,2048]} shadow-bias={-.0006} shadow-normalBias={.06} shadow-radius={5}><orthographicCamera attach="shadow-camera" args={[-26,26,30,-26,1,120]}/></directionalLight>
   <OrbitControls ref={ctl} makeDefault target={TGT} enableZoom={false} enablePan={false} minPolarAngle={.25} maxPolarAngle={1.5} dampingFactor={.08} onStart={()=>{ctl.current.touched=true;setMoved(true)}}/>
   <Rig ctl={ctl}/><Track keys={marks.map(m=>m.k)} els={els}/>
  </Canvas></div>
  <svg className="pointer-events-none absolute inset-0 size-full overflow-visible" aria-hidden="true">{marks.map(({k,lv})=><g key={k} ref={set(k,'g')} className="opacity-0 transition-opacity duration-300"><line ref={set(k,'l0')} stroke="#17181d55" strokeWidth="2.4"/><line ref={set(k,'l1')} stroke="#fff" strokeWidth="1.1"/><g ref={set(k,'c')}><circle r="12" fill="#ffffff38" stroke="#fff" strokeWidth="1.2"/><circle r="4.6" fill={HEX[lv]} stroke="#fff" strokeWidth="1.5"/></g></g>)}</svg>
 </Safe>
 {marks.map(({k,t,v,lv,go,w})=>{const T=go?'button':'div';return <T key={k} ref={set(k,'chip')} onClick={go} className={'glass absolute rounded-2xl px-3.5 py-2 text-left '+(go?'':'pointer-events-none')} style={{left:LBL[k][0]+'%',top:`calc(${LBL[k][1]}% - 37px)`}}><div className="text-xs text-ink/75">{t}</div><div className="text-xl font-semibold leading-tight tracking-tight tabular-nums">{v}</div><div className="flex items-center gap-1.5 text-xs text-ink/75"><i className="size-1.5 rounded-full" style={{background:HEX[lv]}}/>{w||words[lv]}</div></T>})}
 <div className="absolute bottom-1 left-1/2 -translate-x-1/2 text-[13px] text-mute">{moved?<button className="flex items-center gap-1.5 whitespace-nowrap rounded-full px-3 py-1 hover:bg-white/60" onClick={()=>{const c=ctl.current;if(c){c.object.position.set(...HOME);c.target.set(...TGT);c.update()}setMoved(false)}}><RotateCcw size={15}/>Posisi awal</button>:<span className="pointer-events-none flex items-center gap-1.5 whitespace-nowrap px-3 py-1"><Rotate3d size={16}/>Geser untuk memutar</span>}</div>
 </div>}
