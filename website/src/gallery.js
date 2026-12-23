if(document.getElementById('gal')){
const reel=document.getElementById('reel'),tabs=[...document.querySelectorAll('.tabs button')],prev=document.getElementById('prev'),next=document.getElementById('next');
let at=0;
const mark=()=>{tabs.forEach((t,i)=>t.setAttribute('aria-pressed',i===at));prev.disabled=at===0;next.disabled=at===tabs.length-1};
const show=i=>{at=Math.max(0,Math.min(tabs.length-1,i));reel.scrollTo({left:at*reel.clientWidth,behavior:matchMedia('(prefers-reduced-motion:reduce)').matches?'auto':'smooth'});mark()};
tabs.forEach((t,i)=>t.addEventListener('click',()=>show(i)));
prev.addEventListener('click',()=>show(at-1));next.addEventListener('click',()=>show(at+1));
reel.addEventListener('keydown',e=>{const d={ArrowLeft:-1,ArrowRight:1}[e.key];if(d){e.preventDefault();show(at+d)}});
let wait;reel.addEventListener('scroll',()=>{clearTimeout(wait);wait=setTimeout(()=>{if(reel.clientWidth){at=Math.round(reel.scrollLeft/reel.clientWidth);mark()}},120)});
mark()}
