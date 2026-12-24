import {motion} from 'motion/react';
import {HEX} from './lib';
export const Btn=({pri,icon:I,children,className='',...p})=><button {...p} className={`inline-flex shrink-0 items-center gap-2 whitespace-nowrap rounded-full px-4 py-2 text-sm font-medium transition-colors disabled:opacity-45 ${pri?'glass-gelap text-white enabled:hover:brightness-125':'glass-flat text-ink enabled:hover:brightness-105'} ${className}`}>{I&&<I size={16}/>}{children}</button>;
export const Panel=({className='',flat,...p})=><div className={(flat?'glass-daftar':'glass')+' rounded-3xl p-6 '+className} {...p}/>;
export const Bar=({v,lv='ok',color})=><div className="h-1.5 overflow-hidden rounded-full bg-ink/8"><motion.div className="h-full rounded-full" style={{background:color||HEX[lv]}} initial={{width:0}} animate={{width:Math.min(100,v)+'%'}} transition={{duration:.8,ease:'easeOut'}}/></div>;

import logo from './logo.webp?inline';
export const Merek=()=><img src={logo} alt="StarTer" className="h-16 w-auto shrink-0"/>;
