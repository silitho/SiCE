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

const open=new Set();
const duration=m=>m>=2880?num(m/1440,1)+' Tage':m>=90?num(m/60,1)+' Stunden':m+' Minuten';
const kinds={time:'Zeitüberschreitung',crash:'Absturz oder Verbindungsabbruch',stall:'Hänger',illegal:'Illegaler Zug'};

function warnings(run){
  const p=run.problems;if(!p)return null;
  if(!p.checked)return el('p','Zeitüberschreitungen, Abstürze, illegale Züge: nicht verfügbar, das Protokoll dieses Laufs fehlt oder ist leer.','tiny');
  if(!p.list.length)return el('p','✓ Keine Zeitüberschreitung, kein Absturz, kein illegaler Zug im Protokoll.','ok');
  const box=el('div',null,'warn');box.setAttribute('role','alert');
  box.append(el('b','⚠ Achtung: Partien sind nicht sauber zu Ende gegangen'));
  for(const x of p.list)box.append(el('p',`${kinds[x.kind]??x.kind}: ${x.count}× bei „${x.engine}“`));
  return box;
}

// series: [[x,value,error?]]; rules: horizontal lines [value,label]
function chart(title,series,rules){
  const box=el('div'),h=el('h4',title);box.append(h);
  if(series.length<2){box.append(el('p','Noch nicht verfügbar (zu wenige Zwischenstände).','tiny'));return box}
  const all=series.map(s=>s[1]).concat(rules.map(r=>r[0]));
  let lo=Math.min(...all),hi=Math.max(...all);const pad=(hi-lo||1)*.1;lo-=pad;hi+=pad;
  const last=series[series.length-1][0],first=series[0][0],x=v=>(v-first)/(last-first||1)*600,y=v=>160-(v-lo)/(hi-lo)*160;
  const svg=document.createElementNS('http://www.w3.org/2000/svg','svg');
  svg.setAttribute('class','curve');svg.setAttribute('viewBox','0 0 600 160');svg.setAttribute('preserveAspectRatio','none');
  const clip=v=>Math.max(0,Math.min(160,y(v)));
  let s='';
  if(series[0][2]!=null)s+=`<polygon points="${series.map(p=>`${x(p[0])},${clip(p[1]+p[2])}`).concat([...series].reverse().map(p=>`${x(p[0])},${clip(p[1]-p[2])}`)).join(' ')}"/>`;
  for(const [v] of rules)s+=`<line class="rule" x1="0" x2="600" y1="${y(v)}" y2="${y(v)}"/>`;
  s+=`<polyline points="${series.map(p=>`${x(p[0]).toFixed(1)},${y(p[1]).toFixed(1)}`).join(' ')}"/>`;
  svg.innerHTML=s;box.append(svg);
  const end=el('div',null,'ends');end.append(el('span',`Partie ${first}`),el('span',rules.map(r=>r[1]+' '+num(r[0],2)).join(' · ')),el('span',`Partie ${last}: ${num(series[series.length-1][1],2)}`));
  box.append(end);return box;
}

function table(head,rows){
  const wrap=el('div',null,'scroll'),t=el('table'),tr=el('tr');
  for(const h of head)tr.append(el('th',h));
  t.append(tr);
  for(const row of rows){const r=el('tr');for(const c of row){const td=el('td');if(c instanceof Node)td.append(c);else td.textContent=c??'–';r.append(td)}t.append(r)}
  wrap.append(t);return wrap;
}
function bars(items){
  const max=Math.max(1,...items.map(i=>i[1])),box=el('div',null,'bars');
  for(const [label,v] of items){const b=el('i');b.style.width=(v/max*100)+'%';const track=el('span');track.append(b);box.append(el('span',label),track,el('span',v.toLocaleString('de-DE')))}
  return box;
}

function codeLink(run){
  const c=explain(run).code,hex=/^[0-9a-f]{7,40}$/;
  if(!c||!hex.test(c.base)||!hex.test(c.new))return el('p','Geprüfter Code (Commit): nicht verfügbar, beim Lauf nicht gespeichert.','tiny');
  const p=el('p','Geprüfter Code: '),a=el('a',`Vergleich ${c.base.slice(0,7)} → ${c.new.slice(0,7)} auf GitHub`);
  a.href=`https://github.com/silitho/SiCE/compare/${c.base}...${c.new}`;a.target='_blank';a.rel='noopener';
  p.append(a,el('span',' (Commits von Hand hinterlegt)','tiny'));return p;
}

function more(run){
  const d=el('details'),key=run.id;d.open=open.has(key);
  d.append(el('summary','Mehr Zahlen: Tempo, Partiepaare, Verlauf, Bedingungen, Aufschlüsselung'));
  const fill=()=>{
    if(d.children.length>1)return;
    const s=run.stats,pace=run.pace??{},b=run.breakdown;
    const dl=el('dl',null,'nums');
    const left=pace.remaining_minutes!=null?(pace.at_latest?'spätestens ':'')+duration(pace.remaining_minutes):null;
    for(const [k,v] of [['Partien je Minute',pace.per_minute==null?'nicht verfügbar':num(pace.per_minute)],
      [run.sprt?'Ende spätestens (Partiegrenze)':'Voraussichtliches Ende',pace.end?new Date(pace.end*1000).toLocaleString('de-DE',{weekday:'short',hour:'2-digit',minute:'2-digit'}):run.running?'nicht verfügbar':'–'],
      ['Restzeit',left??(run.running?'nicht verfügbar':'–')],
      ['LOS (Wahrsch. besser)',s.los==null?'–':num(s.los)+' %'],['Remisquote',s.draw_ratio==null?'–':num(s.draw_ratio)+' %']]){const c=el('div');c.append(el('dt',k),el('dd',v));dl.append(c)}
    d.append(dl);
    if(pace.basis)d.append(el('p','Tempo berechnet aus: '+pace.basis+'.','tiny'));
    d.append(el('h4',`Partiepaare aus Sicht von „${run.engines[0]??'?'}“ (${s.pairs})`),
      bars(['0 Punkte (zweimal verloren)','½ Punkt','1 Punkt','1½ Punkte','2 Punkte (zweimal gewonnen)'].map((l,i)=>[l,s.penta[i]])));
    d.append(chart('Elo-Verlauf (mit 95-%-Bereich)',run.history.elo,[[0,'Null']]));
    if(run.sprt)d.append(chart('LLR-Verlauf',run.history.llr,[[run.sprt.upper,'angenommen'],[run.sprt.lower,'abgelehnt']]));
    d.append(el('h4','Testbedingungen'),run.conditions.length?table(['',''],run.conditions):el('p','Nicht gespeichert.'),codeLink(run));
    d.append(el('h4',`Nach Farbe („${b.engine??'?'}“)`),table(['Farbe','Siege','Remis','Niederlagen','Punkte'],['white','black'].map(c=>{const [w,dr,l]=b.color[c],n=w+dr+l;return[c==='white'?'Weiß':'Schwarz',w,dr,l,n?num((w+dr/2)/n*100)+' %':'–']})));
    d.append(el('h4','Nach Eröffnung'));
    if(b.openings){d.append(table(['Eröffnung','Partien','Punkte'],b.openings.map(o=>[o.name,o.games,num(o.score)+' %'])));d.append(el('p',`Die häufigsten ${b.openings.length} von ${b.openings_total} Eröffnungen.`,'tiny'))}
    else d.append(el('p','Nicht verfügbar: Die Partien dieses Laufs enthalten keine Eröffnungsnamen.','tiny'));
    d.append(el('h4','Partielänge (Züge)'));
    if(b.length)d.append(el('p',`Im Mittel ${num(b.length.mean)}, kürzeste ${b.length.min}, längste ${b.length.max}.`),bars(b.length.bins));
  };
  if(d.open)fill();
  d.ontoggle=()=>{if(d.open){open.add(key);fill()}else open.delete(key)};
  return d;
}

function machine(){
  const m=state.machine,box=$('machine');if(!m)return;
  const dl=el('dl',null,'nums'),gb=v=>num(v/2**30);
  for(const [k,v] of [['Auslastung (1 / 5 / 15 min)',m.load.map(x=>num(x)).join(' / ')],['Kerne',m.cores.fast?`${m.cores.fast} schnelle + ${m.cores.slow} sparsame`:m.cores.all],['Arbeitsspeicher',m.memory.used?`${gb(m.memory.used)} von ${gb(m.memory.total)} GB`:'nicht verfügbar']]){const c=el('div');c.append(el('dt',k),el('dd',v));dl.append(c)}
  box.replaceChildren(dl,el('h4','Rechenzeit (100 % = ein Kern)'),m.cpu?bars(m.cpu.map(c=>[c.what,c.percent])):el('p','Wird in einigen Sekunden gemessen.','tiny'));
  if(m.cpu)box.append(el('p',`Mittel der letzten ${m.cpu_seconds} Sekunden.`,'tiny'));
  if(m.measuring)box.append(el('p','Gerade läuft eine Tempomessung. Das Archiv wird so lange nicht neu berechnet.','strong'));
}

let shownRun=null;
async function loadArchive(){
  const b=$('loadarchive'),box=$('archive');b.disabled=true;b.textContent='Lade …';
  try{
    const {runs}=await(await fetch('api/archive')).json();
    const rows=runs.map(r=>{
      const open=el('button',r.title??r.id,'link');open.type='button';open.onclick=()=>openRun(r.id);
      const date=new Date(r.changed*1000).toLocaleDateString('de-DE');
      if(r.pending)return[date,r.id,'wird nach der Tempomessung berechnet','','',''];
      const s=r.stats,llr=r.sprt?.llr;
      return[date,open,String(s.games),`${s.wins} / ${s.draws} / ${s.losses}`,s.elo==null?'–':`${signed(s.elo)} ± ${num(s.error)}`,
        /spsa/i.test(r.id)?'Abstimmung (SPSA)':!r.sprt?'kein SPRT':llr==null?'SPRT ohne LLR':llr>=r.sprt.upper?'angenommen':llr<=r.sprt.lower?'abgelehnt':'ohne Entscheidung'];
    });
    box.replaceChildren(table(['Letzte Partie','Test','Partien','S / R / N','Elo','Ergebnis'],rows),el('p','Alle Tests, deren Partien noch im Testordner liegen. Gelöschte Ordner sind nicht verfügbar. Bei Parameter-Abstimmungen (SPSA) sagt Elo nichts über eine Änderung.','tiny'));
    b.textContent='Archiv neu laden';
  }catch(e){b.textContent='Archiv laden (letzter Versuch fehlgeschlagen)'}
  b.disabled=false;
}
async function openRun(id){
  const r=await fetch('api/run?id='+encodeURIComponent(id));if(!r.ok)return;
  shownRun=await r.json();open.add(shownRun.id);
  $('archiverun').replaceChildren(runCard(shownRun));sources();$('archiverun').scrollIntoView();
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
  if(/spsa/i.test(run.id))return'Parameter-Abstimmung (SPSA): Die Partien vergleichen keine feste Änderung.';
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
const value=s=>s.mate!=null?'Matt in '+Math.abs(s.mate)+(s.mate<0?' (gegen sich)':''):s.score!=null?signed(s.score,2):'–';
const rate=v=>v==null?'':v>=1e6?num(v/1e6)+' Mio. Knoten/s':num(v/1e3,0)+' Tsd. Knoten/s';
function liveGame(g){
  const card=el('div',null,'game'),svg=document.createElementNS('http://www.w3.org/2000/svg','svg');
  svg.setAttribute('class','board');svg.setAttribute('viewBox','0 0 800 800');svg.setAttribute('role','img');svg.setAttribute('aria-label','Brett der Partie '+g.number);
  board(svg,g.fen,g.lm);
  const bar=(colour,name)=>{
    const c=colour[0],node=el('div',null,'pl');node.append(el('b'),el('span'),el('time'));
    let t=g.clock[c];const turn=g.clock.turn===c;
    if(turn&&g.clock.age!=null&&t!=null)t=Math.max(0,t-g.clock.age-(Date.now()-got)/1000);
    player(node,colour,name,null,t,turn);return node;
  };
  card.append(el('p',`Partie ${g.number}${g.san?' · '+Math.ceil(g.plies/2)+(g.plies%2?'. ':'… ')+g.san:''}`,'strong'),bar('black',g.black),svg,bar('white',g.white));
  for(const [c,label] of [['w','Weiß'],['b','Schwarz']]){
    const s=g.search[c];if(!s)continue;
    card.append(el('p',`${label}: ${value(s)} · Tiefe ${s.depth??'–'}${s.nps?' · '+rate(s.nps):''}`,'line'));
    if(s.pv)card.append(el('p',s.pv,'pv'));
  }
  const chart=document.createElementNS('http://www.w3.org/2000/svg','svg');
  chart.setAttribute('class','curve');chart.setAttribute('viewBox','0 0 600 160');chart.setAttribute('preserveAspectRatio','none');
  curve(chart,g.curve,g.plies);card.append(chart);return card;
}
function runCard(run){
    const e=explain(run),s=run.stats,d=el('article',null,'run'),h=el('h3',e.title);
    h.append(el('span',run.running?'läuft':'beendet/angehalten','badge'+(run.running?'':' off')));
    d.append(h,el('p',e.text),el('p',verdict(run),'strong'));
    const dl=el('dl',null,'nums'),a=run.engines[0]??'?';
    for(const [k,v] of [['Partien',s.games+(run.total?' / '+run.total:'')],[`Siege „${a}“`,s.wins],['Remis',s.draws],['Niederlagen',s.losses],['Elo (95 %)',s.elo==null?'–':`${signed(s.elo)} ± ${num(s.error)}`]]){const c=el('div');c.append(el('dt',k),el('dd',v));dl.append(c)}
    d.append(dl);
    const warn=warnings(run);if(warn)d.append(warn);
    const p=run.sprt;
    if(p){
      const bar=el('div',null,'llr'),fill=el('i'),v=p.llr??0,share=Math.max(-1,Math.min(1,v/(v<0?-p.lower:p.upper)))*50;
      fill.style.left=(share<0?50+share:50)+'%';fill.style.width=Math.abs(share)+'%';bar.append(fill,el('b'));
      const ends=el('div',null,'ends');ends.append(el('span','abgelehnt '+num(p.lower,2)),el('span','LLR '+(p.llr==null?'noch keiner':num(p.llr,2))),el('span','angenommen '+num(p.upper,2)));
      d.append(bar,ends);
    }
    if(run.running){
      d.append(el('p',`Laufende Partien (${run.live.length}):`));
      const shown=run.live.filter(g=>g.fen),hidden=run.live.filter(g=>!g.fen);
      if(shown.length){const grid=el('div',null,'games');for(const g of shown)grid.append(liveGame(g));
        d.append(grid,el('p','Bewertung aus Sicht der jeweiligen Seite, Kurve: oben gut für Weiß. Die Bretter werden etwa alle 3 Sekunden erneuert.','tiny'))}
      if(hidden.length){const ul=el('ul',null,'boards');
        for(const g of hidden)ul.append(el('li',`Partie ${g.number}: ${g.white} – ${g.black}`));
        d.append(ul,el('p','Brett, Uhren und Bewertung dieser Partien sind nicht verfügbar: Der Lauf wurde ohne Live-Protokoll gestartet.','tiny'))}
    }
    d.append(more(run));
    if(run.finished.length){const b=el('button','Letzte beendete Partie ansehen','btn');b.type='button';b.onclick=()=>{$('source').value=run.id;games();$('replay').scrollIntoView()};d.append(el('p'),b)}
    return d;
}
function runs(){
  const box=$('runs'),y=scrollY;box.replaceChildren();
  if(!state.runs.length){box.append(el('p','Zurzeit keine Testpartien der letzten drei Tage gefunden.'));return}
  for(const run of state.runs)box.append(runCard(run));
  if(scrollY!==y)scrollTo(0,y);
}
const when=t=>t==null?null:new Date(t*1000).toLocaleString('de-DE',{timeZone:'Europe/Berlin',weekday:'short',day:'2-digit',month:'2-digit',hour:'2-digit',minute:'2-digit'})+' Uhr';
const span=m=>{if(m==null)return null;if(m<90)return m+' Min.';const h=Math.floor(m/60),r=m%60;return h<48?`${h} Std. ${r} Min.`:`${Math.floor(h/24)} Tage ${h%24} Std.`};
function facts(pairs){
  const dl=el('dl',null,'nums');
  for(const [k,v] of pairs){const c=el('div');c.append(el('dt',k),el('dd',v??'offen'));dl.append(c)}
  return dl;
}
// One colour per queue position; finished tests are grey
const SHADES=['#2a78d6','#1baf7a','#eda100','#008300','#4a3aa7','#e34948','#e87ba4','#eb6834'];
function timeline(q){
  const parts=q.items.map((item,i)=>({item,n:i+1,min:item.total_minutes,done:item.state.includes('erledigt'),colour:SHADES[i%SHADES.length]})).filter(p=>p.min>0);
  if(!parts.length)return[];
  const sum=parts.reduce((a,p)=>a+p.min,0),bar=el('div',null,'timeline'),key=el('ul',null,'timekey'),late=q.total.at_latest;
  bar.setAttribute('role','img');bar.setAttribute('aria-label','Zeitanteile der Warteschlange, Einzelwerte in der Liste darunter');
  for(const p of parts){
    const share=p.min/sum*100,percent=share<1?'unter 1 %':Math.round(share)+' %';
    const seg=el('span',share>=4?p.n:'');seg.style.flexGrow=p.min;seg.style.background=p.done?'#8a949a':p.colour;
    seg.title=`${p.n}. ${p.item.title}: ${span(p.min)} (${percent})`;
    if(p.item.state==='läuft'&&p.item.remaining_minutes!=null){const gone=el('i');gone.style.width=Math.max(0,Math.min(100,(1-p.item.remaining_minutes/p.min)*100))+'%';seg.append(gone)}
    bar.append(seg);
    const li=el('li'),dot=el('i',p.n);dot.style.background=seg.style.background;
    li.append(dot,el('span',p.item.title),el('b',`${span(p.min)} · ${percent}`));key.append(li);
  }
  const ends=el('div',null,'timeends');
  ends.append(el('span',parts[0].item.start?'Beginn '+when(parts[0].item.start):''),
    el('span',q.total.end?`Ende ${late?'spätestens ':''}${when(q.total.end)}`:'Ende offen'));
  const missing=q.items.length-parts.length;
  return[bar,ends,key,el('p',`Die Breite zeigt den Anteil an der gesamten Dauer${late?', bei SPRT-Tests bis zur Partiegrenze':''}. Beim laufenden Test ist der erledigte Teil abgedunkelt.${missing?` Ohne belegbare Dauer und deshalb nicht im Balken: ${missing}.`:''}`,'tiny')];
}
function queue(){
  const q=state.queue,ol=$('queue'),sum=$('queuesum');ol.replaceChildren();sum.replaceChildren();
  if(!q){ol.append(el('li','Keine Warteschlange hinterlegt.'));return}
  const all=q.total,pre=(flag,word,v)=>v==null?null:(flag?word+' ':'')+v;
  sum.append(el('p',`Noch offen: ${all.items} ${all.items===1?'Test':'Tests'}${all.unknown?`, davon ${all.unknown} ohne belegbare Dauer (nicht in der Summe)`:''}.`,'strong'),
    facts([['Restzeit aller offenen Tests',pre(all.at_latest,'höchstens',span(all.remaining_minutes))],
      ['Alles fertig',pre(all.at_latest,'spätestens',when(all.end))]]),...timeline(q));
  for(const item of q.items){
    const li=el('li'),done=item.state.includes('erledigt'),late=item.at_latest;
    li.append(el('b',item.title),el('span',item.state,'badge'+(item.state==='läuft'?'':' off')),el('p',item.text));
    const games=item.total_games?(item.games!=null?`${item.games} von ${late?'höchstens ':''}${item.total_games} Partien`:`${late?'höchstens ':''}${item.total_games} Partien`):null;
    if(games)li.append(el('p',games,'tiny'));
    li.append(facts(done?[['Tatsächliche Dauer',span(item.total_minutes)],['Fertig seit',when(item.end)]]:
      [[late?'Gesamtdauer höchstens':'Gesamtdauer',span(item.total_minutes)],
       [late?'Restzeit höchstens':'Restzeit',span(item.remaining_minutes)],
       [item.state==='geplant'?(item.earliest?'Start frühestens':'Start voraussichtlich'):'Gestartet',when(item.start)],
       [late?'Fertig spätestens':'Fertig voraussichtlich',when(item.end)]]));
    if(item.note)li.append(el('p',item.note,'tiny'));
    if(item.basis)li.append(el('p',(item.estimate?'Schätzung: ':'Grundlage: ')+item.basis+'.','tiny'));
    ol.append(li);
  }
  $('queuenote').textContent='Zeiten in deutscher Zeit, laufend neu berechnet. Wartende Tests sind direkt hintereinander gerechnet; Pausen dazwischen verschieben alles. Ein SPRT kann lange vor der Partiegrenze entscheiden. Liste und Beschreibungen von Hand gepflegt, Stand '+when(q.changed)+'.';
}

const allRuns=()=>shownRun&&!state.runs.some(r=>r.id===shownRun.id)?[...state.runs,shownRun]:state.runs;
const list=()=>$('source').value==='lichess'?state.lichess:allRuns().find(r=>r.id===$('source').value)?.finished??[];
function sources(){
  const want=[...allRuns().map(r=>[r.id,explain(r).title]),['lichess','Lichess-Bot']],key=JSON.stringify(want);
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
$('loadarchive').onclick=loadArchive;
$('source').onchange=()=>games();$('pick').onchange=load;
document.addEventListener('keydown',e=>{if(e.target.tagName==='SELECT')return;if(e.key==='ArrowLeft')go(at-1);if(e.key==='ArrowRight')go(at+1)});

async function refresh(){
  if(!document.hidden)try{
    const r=await fetch('api/state',{cache:'no-store'});if(!r.ok)throw 0;
    state=await r.json();got=Date.now();$('offline').hidden=true;
    bot();runs();machine();queue();sources();
  }catch(e){$('offline').hidden=false}
  setTimeout(refresh,3000);
}
board($('rboard'),START);
refresh();setInterval(clocks,500);
document.addEventListener('visibilitychange',()=>{if(!document.hidden&&Date.now()-got>5000)fetch('api/state').then(r=>r.json()).then(s=>{state=s;got=Date.now();bot()}).catch(()=>{})});
})();
