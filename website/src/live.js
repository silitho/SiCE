// The current (or last) game of SiCE's Lichess bot. Board and clocks come from the game stream,
// move names and the result from the "current game" of the account. Both are public and need no key.
(()=>{
const BOT='Silitho',API='https://lichess.org/api/',ENGINE=document.currentScript.dataset.engine;
const $=i=>document.getElementById(i),en=document.documentElement.lang==='en',t=(de,e)=>en?e:de;
const START='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
let broken,id,pos,sans=[],game=null,meta=null,view=null,flip=null,since=0,abort,asked=0,pending;
const reset=()=>{pos=[{fen:START,wc:null,bc:null}];sans=[];game=null;meta=null;view=null;flip=null};
reset();
const live=()=>game&&(game.status==='started'||game.status==='created');
const botBlack=()=>meta?.players?.black?.user?.name===BOT;
const shown=()=>view??pos.length-1;

function board(){
  const p=pos[shown()],down=flip??botBlack(),at=(x,y)=>[down?7-x:x,down?7-y:y];
  let s='';
  for(let y=0;y<8;y++)for(let x=0;x<8;x++)s+=`<rect x="${x*100}" y="${y*100}" width="100" height="100" style="fill:var(--${(x+y)%2?'sqd':'sql'})"/>`;
  if(p.lm)for(const q of [p.lm.slice(0,2),p.lm.slice(2,4)]){const [x,y]=at(q.charCodeAt(0)-97,8-q[1]);s+=`<rect x="${x*100}" y="${y*100}" width="100" height="100" fill="#f4a825" opacity=".75"/>`}
  p.fen.split(' ')[0].split('/').forEach((row,y)=>{let x=0;for(const c of row){if(c>='1'&&c<='8'){x+=+c;continue}
    if(!/[pnbrqk]/i.test(c))continue;const [a,b]=at(x,y);s+=`<use href="#${c.toLowerCase()}" class="${c<'a'?'w':'b'}" x="${a*100}" y="${b*100}" width="100" height="100"/>`;x++}});
  $('lboard').innerHTML=s;
}

const time=s=>s==null?'–:––':`${s>=3600?Math.floor(s/3600)+':':''}${String(Math.floor(s/60)%60).padStart(s>=3600?2:1,'0')}:${String(Math.floor(s%60)).padStart(2,'0')}`;
const SET={p:8,n:2,b:2,r:2,q:1},VALUE={p:1,n:3,b:3,r:5,q:9};
// What each side has lost, and how far White is ahead in material. A promoted piece stands for a pawn.
function material(fen){
  const n={},lost={};let ahead=0;
  for(const ch of fen.split(' ')[0])n[ch]=(n[ch]||0)+1;
  for(const c of 'wb'){
    const own=k=>n[c==='w'?k.toUpperCase():k]||0;let extra=0;
    lost[c]={};
    for(const k in SET){ahead+=(c==='w'?1:-1)*VALUE[k]*own(k);if(k!=='p'){extra+=Math.max(0,own(k)-SET[k]);lost[c][k]=Math.max(0,SET[k]-own(k))}}
    lost[c].p=Math.max(0,8-own('p')-extra);
  }
  return {lost,ahead};
}
function players(){
  const m=material(pos[shown()].fen);
  const down=flip??botBlack(),last=pos[pos.length-1],turn=last.fen.split(' ')[1];
  for(const [el,colour] of [[$('bot'),down?'black':'white'],[$('top'),down?'white':'black']]){
    const p=meta?.players?.[colour],c=colour[0],[mark,name,rating,clock]=el.children;
    mark.className=c;
    const label=(p?.user?.title?p.user.title+' ':'')+(p?.user?.name??t('Unbekannt','Anonymous'));
    if(name.textContent!==label){
      const a=document.createElement(p?.user?.name?'a':'span');a.textContent=label;
      if(p?.user?.name){a.href=`https://lichess.org/@/${encodeURIComponent(p.user.name)}`;a.title=t('Profil auf Lichess','Profile on Lichess')}
      name.replaceChildren(a);
    }
    const other=c==='w'?'b':'w',ahead=c==='w'?m.ahead:-m.ahead;
    let taken='';for(const k in SET)for(let i=0;i<m.lost[other][k];i++)taken+=`<svg viewBox="12 6 76 84" aria-hidden="true"><use href="#${k}" class="${other}" width="100" height="100"/></svg>`;
    const html=[colour==='white'?t('Weiß','White'):t('Schwarz','Black'),Number(p?.rating)||''].filter(Boolean).join(' · ')+(taken?` <span class="cap">${taken}</span>`:'')+(ahead>0?` <strong>+${ahead}</strong>`:'');
    if(rating.dataset.html!==html)rating.innerHTML=rating.dataset.html=html;
    const running=live()&&view===null&&turn===c&&pos.length>2;
    let s=pos[shown()][c+'c'];
    if(running&&s!=null)s=Math.max(0,s-(Date.now()-since)/1000);
    clock.textContent=time(s);
    el.classList.toggle('turn',live()&&turn===c);
  }
}

const reasons={mate:['Matt','Checkmate'],resign:['Aufgabe','resignation'],outoftime:['Zeit abgelaufen','time out'],timeout:['Partie verlassen','left the game'],stalemate:['Patt','stalemate'],draw:['Remis','draw'],aborted:['Abgebrochen','aborted']};
function text(){
  const s=$('state');s.classList.toggle('on',!!live());
  if(!game)return;
  if(live())s.textContent=t('SiCE spielt gerade','SiCE is playing now');
  else{
    const w=game.winner,score=w?(w==='white'?'1-0':'0-1'):game.status==='aborted'?'':'½-½';
    const why=reasons[game.status]?.[en?1:0];
    s.textContent=t('Letzte Partie','Last game')+(score?': '+score:'')+(why&&!(game.status==='draw'&&!w)?` (${why})`:'');
  }
  const c=game.clock,kind={bullet:'Bullet',blitz:'Blitz',rapid:t('Schnellschach','Rapid'),classical:t('Klassisch','Classical')}[game.speed]??game.speed;
  $('info').textContent=[c?`${kind} ${c.initial/60}+${c.increment}`:kind,game.rated?t('gewertet','rated'):t('ungewertet','casual'),game.opening?.name].filter(Boolean).join(' · ');
  $('ext').href=`https://lichess.org/${id}${botBlack()?'/black':''}`;
}

function moves(){
  const ol=$('moves'),n=shown();let h='';
  for(let i=1;i<pos.length;i++){if(i%2)h+=`<li>${(i+1)/2}.</li>`;h+=`<li><button type="button" data-p="${i}" aria-current="${i===n}"></button></li>`}
  ol.innerHTML=h||'';
  ol.querySelectorAll('button').forEach(b=>b.textContent=sans[b.dataset.p-1]??'…');
  const cur=ol.querySelector('[aria-current=true]');
  if(cur)ol.scrollTop=view===null?ol.scrollHeight:cur.offsetTop-ol.offsetTop-100;
  $('first').disabled=$('prev').disabled=n===0;$('next').disabled=$('last').disabled=n===pos.length-1;
}
// --- evaluation ------------------------------------------------------------------------------
// SiCE as WebAssembly in a worker, one position after the other: first the one shown, then the
// latest, then the rest of the game for the curve. Scores are from White's point of view.
const scores=new Map(),calls=new Map();
let worker,ready=false,thinking=false,lines=[],nextId=1;
const call=(op,arg)=>new Promise(done=>{calls.set(nextId,done);worker.postMessage({id:nextId++,op,arg})});
const noEngine=()=>{ready=false;worker?.terminate();$('bar').hidden=$('evbox').hidden=true};
function engine(){
  if(!ENGINE||!window.Worker||!window.WebAssembly)return;
  worker=new Worker(ENGINE);worker.onerror=noEngine;
  worker.onmessage=async({data})=>{
    if(data.failed)return noEngine();
    if(data.ready){await call('cmd','setoption name UCI_AnalyseMode value true');ready=true;$('evbox').hidden=$('bar').hidden=false;return draw()}
    if(data.line!==undefined){lines.push(data.line);return}
    calls.get(data.id)?.(data.value);calls.delete(data.id);
  };
}
const wanted=()=>[pos[shown()],...[...pos].reverse()].find(p=>!scores.has(p.fen));
async function think(){
  if(thinking||!ready)return;
  thinking=true;
  let p;
  while($('think').checked&&!document.hidden&&game&&(p=wanted())){
    await call('cmd','position fen '+p.fen);
    const at=await call('state'),white=p.fen.split(' ')[1]==='w';
    let v=null;
    if(at.result!=='*')v={end:at.result};
    else{
      lines=[];await call('cmd','go movetime 500');
      for(const l of lines){const x=l.match(/^info depth (\d+) .*score (cp|mate) (-?\d+) (?!lowerbound|upperbound)/);if(x)v={depth:+x[1],mate:x[2]==='mate',value:x[3]*(white?1:-1)}}
    }
    scores.set(p.fen,v);evaluation();
  }
  thinking=false;
}
// White's share of the bar and of the curve, from 0 to 1.
const share=v=>v.end?{'1-0':1,'0-1':0}[v.end]??.5:v.mate?(v.value>0?1:0):1/(1+10**(-v.value/400));
const scoreText=v=>v.end?v.end.replaceAll('1/2','½'):v.mate?(v.value>0?'+':'-')+t('Matt ','mate ')+Math.abs(v.value)
  :(v.value/100).toLocaleString(en?'en':'de',{minimumFractionDigits:2,signDisplay:'exceptZero'});
function evaluation(){
  if(!ready)return;
  const v=scores.get(pos[shown()].fen),bar=$('bar'),down=flip??botBlack();
  if(v){
    bar.firstElementChild.style.height=share(v)*100+'%';
    $('score').textContent=scoreText(v)+(v.depth?` · ${t('Tiefe','depth')} ${v.depth}`:'');
    bar.setAttribute('aria-label',t('Bewertung ','Evaluation ')+scoreText(v));
  }else{$('score').textContent='…';if(!$('think').checked)bar.firstElementChild.style.height='50%'}
  bar.classList.toggle('down',down);
  const n=pos.length-1,x=i=>n?i*100/n:0;
  let d='',last=-2;
  pos.forEach((p,i)=>{const s=scores.get(p.fen);if(!s)return;d+=`${last===i-1?'L':'M'}${x(i).toFixed(2)} ${(40-40*share(s)).toFixed(2)}`;last=i});
  $('curve').innerHTML=`<path class="mid" d="M0 20H100"/><path class="now" d="M${x(shown())} 0V40"/><path class="line" d="${d}"/>`;
}
$('curve').onclick=e=>{const r=$('curve').getBoundingClientRect();go(Math.round((e.clientX-r.left)/r.width*(pos.length-1)))};
$('think').onchange=()=>{evaluation();think()};
document.addEventListener('visibilitychange',()=>think());

// --- the bot's ratings and today's games -----------------------------------------------------
const KINDS=[['bullet','Bullet','Bullet'],['blitz','Blitz','Blitz'],['rapid','Schnellschach','Rapid']];
const json=async path=>{const r=await fetch(API+path,{headers:{Accept:'application/json'}});if(!r.ok)throw r.status;return r.json()};
async function bot(){
  if(!document.hidden)try{
    const [user,activity]=await Promise.all([json(`user/${BOT}`),json(`user/${BOT}/activity`)]);
    $('ratings').textContent=KINDS.filter(k=>user.perfs?.[k[0]]?.games).map(k=>`${en?k[2]:k[1]} ${user.perfs[k[0]].rating}`).join(' · ');
    const now=Date.now(),games=activity.find(a=>a.interval.start<=now&&now<a.interval.end)?.games??{},sum={win:0,draw:0,loss:0};
    for(const [k] of [...KINDS,['classical']])for(const r in sum)sum[r]+=games[k]?.[r]??0;
    $('today').textContent=sum.win+sum.draw+sum.loss?t(`Heute (UTC): ${sum.win} gewonnen, ${sum.draw} remis, ${sum.loss} verloren`,`Today (UTC): ${sum.win} won, ${sum.draw} drawn, ${sum.loss} lost`):t('Heute (UTC) noch keine beendete Partie.','No finished game yet today (UTC).');
    $('sice').hidden=false;
  }catch(e){}
}

const draw=()=>{board();players();text();moves();evaluation();think()};
const later=()=>{if(!pending)pending=requestAnimationFrame(()=>{pending=0;draw()})};

const current=async()=>{const r=await fetch(`${API}user/${BOT}/current-game?moves=true&clocks=true&opening=true`,{headers:{Accept:'application/json'}});if(!r.ok)throw r.status;return r.json()};
function take(g){game=g;sans=g.moves?g.moves.split(' '):[];meta??={players:g.players};later()}

async function stream(gameId){
  abort?.abort();abort=new AbortController();broken=false;
  const r=await fetch(`${API}stream/game/${gameId}`,{signal:abort.signal});if(!r.ok)throw r.status;
  const read=r.body.pipeThrough(new TextDecoderStream()).getReader();let buf='';
  for(;;){
    const {value,done}=await read.read();if(done)break;
    const lines=(buf+value).split('\n');buf=lines.pop();
    for(const line of lines){
      if(!line.trim())continue;const d=JSON.parse(line);
      if(d.players){meta=d;later();continue}
      if(!d.fen)continue;
      if(!d.lm){pos[0]=d;later();continue}
      pos.push(d);since=Date.now();later();
    }
  }
}

async function poll(){
  let wait=10000;
  if(!document.hidden)try{
    const g=await current();asked=Date.now();
    if(g.id!==id||(broken&&(g.status==='started'||g.status==='created'))){
      id=g.id;reset();take(g);const end=()=>{if(id===g.id)broken=true};stream(g.id).then(end,end);
    }else take(g);
    if(live())wait=5000;
  }catch(e){wait=60000;$('state').classList.remove('on');$('state').textContent=t('Lichess ist gerade nicht erreichbar. Neuer Versuch in einer Minute.','Lichess cannot be reached right now. Trying again in a minute.')}
  setTimeout(poll,wait);
}

const go=n=>{n=Math.max(0,Math.min(pos.length-1,n));view=n===pos.length-1?null:n;draw()};
$('first').onclick=()=>go(0);$('prev').onclick=()=>go(shown()-1);$('next').onclick=()=>go(shown()+1);$('last').onclick=()=>go(pos.length-1);
$('moves').onclick=e=>{const p=e.target.dataset.p;if(p)go(+p)};
$('flip').onclick=()=>{flip=!(flip??botBlack());draw()};
addEventListener('keydown',e=>{const d={ArrowLeft:-1,ArrowRight:1}[e.key];if(d&&!e.metaKey&&!e.altKey){e.preventDefault();go(shown()+d)}});
setInterval(()=>{if(live()&&view===null)players()},500);
engine();draw();poll();bot();setInterval(bot,120000);
})();
