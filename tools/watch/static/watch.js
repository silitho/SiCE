'use strict';
(()=>{
const $=i=>document.getElementById(i);
const START='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR';
let state=null,got=0,game=null,at=0,listed='';
const el=(tag,text,cls)=>{const e=document.createElement(tag);if(text!=null)e.textContent=text;if(cls)e.className=cls;return e};
const num=(v,d=1)=>v.toLocaleString('de-DE',{minimumFractionDigits:d,maximumFractionDigits:d});
const signed=(v,d=1)=>(v>0?'+':'')+num(v||0,d);
const score=p=>p.mate!=null?(p.mate<0?'−':'+')+'Matt in '+Math.abs(p.mate):p.score!=null?signed(p.score,2):null;

function board(svg,fen,lm,flip){
  const xy=(x,y)=>[flip?7-x:x,flip?7-y:y];let s='';
  for(let y=0;y<8;y++)for(let x=0;x<8;x++)s+=`<rect x="${x*100}" y="${y*100}" width="100" height="100" style="fill:var(--${(x+y)%2?'sqd':'sql'})"/>`;
  if(lm)for(const q of [lm.slice(0,2),lm.slice(2,4)]){const [x,y]=xy(q.charCodeAt(0)-97,8-q[1]);s+=`<rect x="${x*100}" y="${y*100}" width="100" height="100" fill="#f4a825" opacity=".75"/>`}
  fen.split(' ')[0].split('/').forEach((row,y)=>{let x=0;for(const c of row){if(c>='1'&&c<='8'){x+=+c;continue}
    if(!/[pnbrqk]/i.test(c))continue;const [a,b]=xy(x,y);s+=`<use href="#${c.toLowerCase()}" class="${c<'a'?'w':'b'}" x="${a*100}" y="${b*100}" width="100" height="100"/>`;x++}});
  svg.innerHTML=s;
}

// points: [{ply,score|mate}] from White's view; the scale ends at ±6 pawns
function curve(svg,points,plies,mark){
  if(!points.length){svg.innerHTML='';return}
  const max=Math.max(plies,2),x=p=>p/max*600,y=v=>80-Math.max(-6,Math.min(6,v))*13;
  const line=points.map(p=>`${x(p.ply).toFixed(1)},${y(p.mate!=null?(p.mate<0?-6:6):p.score).toFixed(1)}`).join(' ');
  svg.innerHTML=`<line x1="0" x2="600" y1="80" y2="80"/><polyline points="${line}"/>`+(mark!=null?`<line class="at" x1="${x(mark)}" x2="${x(mark)}" y1="0" y2="160"/>`:'');
}

const clock=s=>s==null?'':`${s>=3600?Math.floor(s/3600)+':':''}${String(Math.floor(s/60)%60).padStart(2,'0')}:${String(Math.floor(s%60)).padStart(2,'0')}`;
function player(node,colour,name,extra,time,turn){
  node.dataset.colour=colour;
  node.children[0].textContent=name??'';node.children[1].textContent=[colour==='white'?'Weiß':'Schwarz',extra].filter(Boolean).join(' · ');node.children[2].textContent=clock(time);
  node.classList.toggle('turn',!!turn);
}

function moveList(ol,plies,current,pick){
  const near=ol.scrollHeight-ol.scrollTop-ol.clientHeight<40,pos=ol.scrollTop;
  ol.replaceChildren();
  for(let i=1;i<plies.length;i++){
    if(i%2)ol.append(el('li',(i+1)/2+'.'));
    const li=el('li'),b=el(pick?'button':'span',plies[i].san);
    if(pick){b.type='button';b.onclick=()=>pick(i);b.setAttribute('aria-current',i===current)}
    li.append(b);ol.append(li);
  }
  ol.scrollTop=!pick&&near?ol.scrollHeight:pos;
}

const reasons={mate:'Matt',resign:'Aufgabe',outoftime:'Zeit abgelaufen',timeout:'Partie verlassen',stalemate:'Patt',draw:'Remis',aborted:'abgebrochen'};
function clocks(){
  const g=state?.bot;if(!g)return;
  const flip=g.sice==='black',last=g.plies[g.plies.length-1],turn=last.fen.split(' ')[1];
  for(const [node,colour] of [[$('bottom'),flip?'black':'white'],[$('top'),flip?'white':'black']]){
    const p=g.players[colour],c=colour[0];
    let t=g.clock[c];
    if(!g.over&&turn===c&&g.plies.length>2)t=Math.max(0,t-g.clock.age-(Date.now()-got)/1000);
    player(node,colour,(p.title?p.title+' ':'')+(p.name??'?'),p.rating,t,!g.over&&turn===c);
  }
}
function bot(){
  const g=state.bot,s=$('botstate');
  if(!g){s.textContent='Zurzeit ist keine Partie im Protokoll des Bots.';s.classList.remove('on');board($('lboard'),START);return}
  const last=g.plies[g.plies.length-1];
  board($('lboard'),last.fen,last.lm,g.sice==='black');clocks();
  s.classList.toggle('on',!g.over);
  const result=g.winner?(g.winner==='white'?'1-0':'0-1'):g.status==='aborted'?'':'½-½';
  s.textContent=g.over?`Letzte Partie: ${result} (${reasons[g.status]??g.status??'beendet'})`:'SiCE spielt gerade';
  const kind={bullet:'Bullet',blitz:'Blitz',rapid:'Schnellschach'}[g.speed]??g.speed??'';
  $('botinfo').textContent=`${kind} ${g.tc[0]/60}+${g.tc[1]} · ${g.rated?'gewertet':'ungewertet'} · letzter Zug: ${last.san??'noch keiner'}`;
  const i=g.search??{},ev=i.evaluation;
  const fields=[['Bewertung (aus SiCEs Sicht)',ev==null?null:ev.startsWith('#')?'Matt '+ev.slice(1):signed(+ev,2)],['Suchtiefe',i.depth],['Knoten',i.nodes],['Knoten je Sekunde',i.speed?.replace('nps','')]];
  $('search').replaceChildren(...fields.map(([k,v])=>{const d=el('div');d.append(el('dt',k),el('dd',v??'–'));return d}));
  $('pv').textContent=i.pv?'Erwartete Zugfolge: '+i.pv:'';
  curve($('botcurve'),g.curve,g.plies.length-1);
  moveList($('botmoves'),g.plies);
}

function explain(run){
  const entry=state.queue?.items?.find(q=>q.folder&&(run.id===q.folder||run.id.startsWith(q.folder+'/')));
  if(entry)return entry;
  if(run.sprt)return{title:run.id.split('/').pop(),text:run.new===run.base?`Geprüft wird eine Änderung: das neue Programm („new“) gegen das Vergleichsprogramm („base“), beide melden sich als ${run.new}.`:`Geprüft wird, ob „${run.new}“ stärker ist als „${run.base}“.`};
  return{title:run.id,text:`Vergleich „${run.engines.join('“ gegen „')}“. Keine Beschreibung hinterlegt.`};
}
function verdict(run){
  const s=run.stats,p=run.sprt,a=run.engines[0];
  if(p){
    if(p.llr!=null&&p.llr>=p.upper)return`Entschieden: Die Änderung ist angenommen (mehr als ${signed(p.elo0,0)} Elo).`;
    if(p.llr!=null&&p.llr<=p.lower)return`Entschieden: Die Änderung ist abgelehnt (kein Hinweis auf ${signed(p.elo1,0)} Elo).`;
    return run.running?'Noch nicht entschieden, der Test läuft weiter.':'Ohne Entscheidung beendet oder angehalten.';
  }
  const state_=run.running?'Zwischenstand':'Endstand';
  if(s.elo==null)return`${state_}: noch zu wenige Partien.`;
  if(Math.abs(s.elo)>s.error)return`${state_}: „${a}“ ist ${s.elo>0?'stärker':'schwächer'}; der Abstand ist größer als die Unsicherheit. Feste Partienzahl, kein SPRT.`;
  return`${state_}: noch kein sicherer Unterschied. Feste Partienzahl, kein SPRT.`;
}
function runs(){
  const box=$('runs');box.replaceChildren();
  if(!state.runs.length){box.append(el('p','Zurzeit keine Testpartien der letzten drei Tage gefunden.'));return}
  for(const run of state.runs){
    const e=explain(run),s=run.stats,d=el('article',null,'run'),h=el('h3',e.title);
    h.append(el('span',run.running?'läuft':'beendet/angehalten','badge'+(run.running?'':' off')));
    d.append(h,el('p',e.text),el('p',verdict(run),'strong'));
    const dl=el('dl',null,'nums'),a=run.engines[0]??'?';
    for(const [k,v] of [['Partien',s.games+(run.total?' / '+run.total:'')],[`Siege „${a}“`,s.wins],['Remis',s.draws],['Niederlagen',s.losses],['Elo (95 %)',s.elo==null?'–':`${signed(s.elo)} ± ${num(s.error)}`]]){const c=el('div');c.append(el('dt',k),el('dd',v));dl.append(c)}
    d.append(dl);
    const p=run.sprt;
    if(p){
      const bar=el('div',null,'llr'),fill=el('i'),v=p.llr??0,share=Math.max(-1,Math.min(1,v/(v<0?-p.lower:p.upper)))*50;
      fill.style.left=(share<0?50+share:50)+'%';fill.style.width=Math.abs(share)+'%';bar.append(fill,el('b'));
      const ends=el('div',null,'ends');ends.append(el('span','abgelehnt '+num(p.lower,2)),el('span','LLR '+(p.llr==null?'noch keiner':num(p.llr,2))),el('span','angenommen '+num(p.upper,2)));
      d.append(bar,ends);
    }
    if(run.running){
      d.append(el('p',`Laufende Partien (${run.live.length}):`));
      const ul=el('ul',null,'boards');
      for(const g of run.live)ul.append(el('li',`Partie ${g.number}: ${g.white} – ${g.black}`));
      d.append(ul,el('p','Brett, Uhren, letzter Zug, Bewertung, Tiefe und Hauptvariante dieser Partien sind nicht verfügbar: fastchess schreibt eine Partie erst, wenn sie beendet ist.','tiny'));
    }
    if(run.finished.length){const b=el('button','Letzte beendete Partie ansehen','btn');b.type='button';b.onclick=()=>{$('source').value=run.id;games();$('replay').scrollIntoView()};d.append(el('p'),b)}
    box.append(d);
  }
}
function queue(){
  const q=state.queue,ol=$('queue');ol.replaceChildren();
  if(!q){ol.append(el('li','Keine Warteschlange hinterlegt.'));return}
  for(const item of q.items){
    const running=state.runs.some(r=>r.running&&item.folder&&(r.id===item.folder||r.id.startsWith(item.folder+'/')));
    const li=el('li'),h=el('b',item.title);
    li.append(h,el('span',running?'läuft':item.status??'geplant','badge'+(running?'':' off')),el('p',item.text));ol.append(li);
  }
  $('queuenote').textContent='Die Warteschlange ist von Hand gepflegt, Stand '+new Date(q.changed*1000).toLocaleString('de-DE')+'.';
}

const list=()=>$('source').value==='lichess'?state.lichess:state.runs.find(r=>r.id===$('source').value)?.finished??[];
function sources(){
  const want=[...state.runs.map(r=>[r.id,explain(r).title]),['lichess','Lichess-Bot']],key=JSON.stringify(want);
  if(key!==listed){const old=$('source').value;$('source').replaceChildren(...want.map(([v,t])=>new Option(t,v)));if(want.some(w=>w[0]===old))$('source').value=old;listed=key}
  if(game)games(true);else games();
}
function games(keep){
  const sel=$('pick');
  if(keep===true&&document.activeElement===sel)return;
  const old=sel.value;
  sel.replaceChildren(new Option('– wählen –',''),...list().map(g=>new Option(`${g.n+1}: ${g.white} – ${g.black} ${g.result??''}${g.opening?' · '+g.opening:''}`,g.n)));
  if(keep===true)sel.value=old;else if(list().length){sel.value=list()[0].n;load()}
}
async function load(){
  if($('pick').value==='')return;
  const r=await fetch(`api/game?run=${encodeURIComponent($('source').value)}&n=${$('pick').value}`);
  if(!r.ok)return;
  game=await r.json();at=game.plies.length-1;show();
}
function show(){
  if(!game){board($('rboard'),START);return}
  const t=game.tags,p=game.plies[at];
  board($('rboard'),p.fen,p.lm);
  const clockOf=c=>{for(let i=at;i>0;i--)if(game.plies[i].clock!=null&&(i%2===1)===(c==='w'))return game.plies[i].clock;return null};
  player($('rbottom'),'white',t.White,null,clockOf('w'));player($('rtop'),'black',t.Black,null,clockOf('b'));
  $('rtitle').textContent=`${t.White} – ${t.Black}: ${t.Result}`;
  $('ropening').textContent=[t.ECO,t.Opening].filter(Boolean).join(' ')||'Kein Eröffnungsname in der Partie.';
  const info=[at?`Zug ${Math.ceil(at/2)}${at%2?'.':'…'} ${p.san}`:'Anfangsstellung'];
  if(score(p))info.push('Bewertung '+score(p)+' (Sicht Weiß)');
  if(p.depth)info.push('Tiefe '+p.depth);
  if(p.time!=null)info.push('Zugzeit '+num(p.time,2)+' s');
  if(game.error)info.push(game.error);
  $('rinfo').textContent=info.join(' · ');
  curve($('rcurve'),game.plies.map((q,i)=>({...q,ply:i})).filter(q=>q.score!=null||q.mate!=null),game.plies.length-1,at);
  moveList($('rmoves'),game.plies,at,i=>{at=i;show()});
}
const go=i=>{if(game){at=Math.max(0,Math.min(game.plies.length-1,i));show()}};
$('first').onclick=()=>go(0);$('prev').onclick=()=>go(at-1);$('next').onclick=()=>go(at+1);$('last').onclick=()=>go(1e9);
$('source').onchange=()=>games();$('pick').onchange=load;
document.addEventListener('keydown',e=>{if(e.target.tagName==='SELECT')return;if(e.key==='ArrowLeft')go(at-1);if(e.key==='ArrowRight')go(at+1)});

async function refresh(){
  if(!document.hidden)try{
    const r=await fetch('api/state',{cache:'no-store'});if(!r.ok)throw 0;
    state=await r.json();got=Date.now();$('offline').hidden=true;
    bot();runs();queue();sources();
  }catch(e){$('offline').hidden=false}
  setTimeout(refresh,3000);
}
board($('rboard'),START);
refresh();setInterval(clocks,500);
document.addEventListener('visibilitychange',()=>{if(!document.hidden&&Date.now()-got>5000)fetch('api/state').then(r=>r.json()).then(s=>{state=s;got=Date.now();bot()}).catch(()=>{})});
})();
