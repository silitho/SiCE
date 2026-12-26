// The current (or last) game of SiCE's Lichess bot. Board and clocks come from the game stream,
// move names and the result from the "current game" of the account. Both are public and need no key.
(()=>{
const BOT='Silitho',API='https://lichess.org/api/';
const $=i=>document.getElementById(i),en=document.documentElement.lang==='en',t=(de,e)=>en?e:de;
const START='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w';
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
function players(){
  const down=flip??botBlack(),last=pos[pos.length-1],turn=last.fen.split(' ')[1];
  for(const [el,colour] of [[$('bot'),down?'black':'white'],[$('top'),down?'white':'black']]){
    const p=meta?.players?.[colour],c=colour[0],[mark,name,rating,clock]=el.children;
    mark.className=c;
    name.textContent=p?(p.user?.title?p.user.title+' ':'')+(p.user?.name??t('Unbekannt','Anonymous')):t('Unbekannt','Anonymous');
    rating.textContent=[colour==='white'?t('Weiß','White'):t('Schwarz','Black'),p?.rating].filter(Boolean).join(' · ');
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
  ol.querySelectorAll('button').forEach(b=>b.textContent=sans[b.dataset.p-1]??pos[b.dataset.p].lm);
  const cur=ol.querySelector('[aria-current=true]');
  if(cur)ol.scrollTop=view===null?ol.scrollHeight:cur.offsetTop-ol.offsetTop-100;
  $('first').disabled=$('prev').disabled=n===0;$('next').disabled=$('last').disabled=n===pos.length-1;
}
const draw=()=>{board();players();text();moves()};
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
draw();poll();
})();
