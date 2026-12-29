'use strict';
(()=>{
const $=i=>document.getElementById(i);
// Language: the address (?lang=), the button, benchlab.ini, then the browser
const pick=v=>v==='de'||v==='en'?v:null;
let stored=null;try{stored=localStorage.getItem('lang')}catch(e){}
const LANG=pick(new URLSearchParams(location.search).get('lang'))??pick(stored)??pick(document.documentElement.dataset.default)??(navigator.language.toLowerCase().startsWith('de')?'de':'en');
const T=(de,en)=>LANG==='de'?de:en,LOCALE=T('de-DE','en-GB');
const api=(path,query)=>`api/${path}?lang=${LANG}${query?'&'+query:''}`;
document.documentElement.lang=LANG;
$('lang').textContent=T('English','Deutsch');
$('lang').onclick=()=>{const other=T('en','de');try{localStorage.setItem('lang',other)}catch(e){}const u=new URL(location.href);u.searchParams.set('lang',other);location.replace(u)};
for(const [id,de,en] of [['lboard','Schachbrett','Chessboard'],['rboard','Schachbrett','Chessboard'],['big','Großbild','Big screen'],['first','Zum Anfang','To the start'],['prev','Vorheriger Zug','Previous move'],['next','Nächster Zug','Next move'],['last','Zum Ende','To the end']])$(id).setAttribute('aria-label',T(de,en));
const START='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR';
let state=null,got=0,game=null,at=0,listed='';
const el=(tag,text,cls)=>{const e=document.createElement(tag);if(text!=null)e.textContent=text;if(cls)e.className=cls;return e};
const num=(v,d=1)=>v.toLocaleString(LOCALE,{minimumFractionDigits:d,maximumFractionDigits:d});
const signed=(v,d=1)=>(v>0?'+':'')+num(v||0,d);
const score=p=>p.mate!=null?(p.mate<0?'−':'+')+T('Matt in ','mate in ')+Math.abs(p.mate):p.score!=null?signed(p.score,2):null;

function board(svg,fen,lm,flip){
  const xy=(x,y)=>[flip?7-x:x,flip?7-y:y];let s='';
  for(let y=0;y<8;y++)for(let x=0;x<8;x++)s+=`<rect x="${x*100}" y="${y*100}" width="100" height="100" style="fill:var(--${(x+y)%2?'sqd':'sql'})"/>`;
  if(lm)for(const q of [lm.slice(0,2),lm.slice(2,4)]){const [x,y]=xy(q.charCodeAt(0)-97,8-q[1]);s+=`<rect x="${x*100}" y="${y*100}" width="100" height="100" fill="#f4a825" opacity=".75"/>`}
  fen.split(' ')[0].split('/').forEach((row,y)=>{let x=0;for(const c of row){if(c>='1'&&c<='8'){x+=+c;continue}
    if(!/[pnbrqk]/i.test(c))continue;const [a,b]=xy(x,y);s+=`<use href="#${c.toLowerCase()}" class="${c<'a'?'w':'b'}" x="${a*100}" y="${b*100}" width="100" height="100"/>`;x++}});
  svg.innerHTML=s;
}

// Pieces on the board and plies since the last capture or pawn move, as one line
function material(fen){
  const parts=fen.split(' '),count={};for(const c of parts[0])count[c]=(count[c]??0)+1;
  const names=T({q:['Dame','Damen'],r:['Turm','Türme'],b:['Läufer','Läufer'],n:['Springer','Springer'],p:['Bauer','Bauern']},{q:['queen','queens'],r:['rook','rooks'],b:['bishop','bishops'],n:['knight','knights'],p:['pawn','pawns']}),worth={q:9,r:5,b:3,n:3,p:1};
  let diff=0;const more=[[],[]];
  for(const k of 'qrbnp'){const d=(count[k.toUpperCase()]??0)-(count[k]??0);diff+=d*worth[k];if(d)more[d>0?0:1].push(Math.abs(d)+' '+names[k][Math.abs(d)>1?1:0])}
  const has=T(['Weiß','Schwarz'],['White','Black']).map((c,i)=>more[i].length?T(`${c} hat ${more[i].join(' und ')} mehr`,`${c} is up ${more[i].join(' and ')}`):null).filter(Boolean);
  const text=has.length?`Material: ${has.join(', ')}${diff?` (${diff>0?T('Weiß','White'):T('Schwarz','Black')} +${Math.abs(diff)})`:T(' (Wert gleich)',' (equal value)')}`:T('Material gleich','Material equal');
  const half=Number(parts[4]??0);
  return text+T(` · 50-Züge-Zähler: ${Math.floor(half/2)} von 50`,` · fifty-move counter: ${Math.floor(half/2)} of 50`);
}
const pgnLink=(run,n,text)=>{const a=el('a',text);a.href=`api/pgn?run=${encodeURIComponent(run)}`+(n==null?'':`&n=${n}`);a.download='';return a};

const open=new Set();
const duration=m=>m>=2880?num(m/1440,1)+T(' Tage',' days'):m>=90?num(m/60,1)+T(' Stunden',' hours'):m+T(' Minuten',' minutes');
const kinds=T({time:'Zeitüberschreitung',crash:'Absturz oder Verbindungsabbruch',stall:'Hänger',illegal:'Illegaler Zug'},{time:'Time forfeit',crash:'Crash or disconnect',stall:'Hang',illegal:'Illegal move'});

function warnings(run){
  const p=run.problems;if(!p)return null;
  if(!p.checked)return el('p',T('Zeitüberschreitungen, Abstürze, illegale Züge: nicht verfügbar, das Protokoll dieses Laufs fehlt oder ist leer.','Time forfeits, crashes, illegal moves: not available, the log of this run is missing or empty.'),'tiny');
  if(!p.list.length)return el('p',T('✓ Keine Zeitüberschreitung, kein Absturz, kein illegaler Zug im Protokoll.','✓ No time forfeit, no crash, no illegal move in the log.'),'ok');
  const box=el('div',null,'warn');box.setAttribute('role','alert');
  box.append(el('b',T('⚠ Achtung: Partien sind nicht sauber zu Ende gegangen','⚠ Warning: games did not end properly')));
  for(const x of p.list)box.append(el('p',`${kinds[x.kind]??x.kind}: ${x.count}× bei „${x.engine}“`));
  return box;
}

// series: [[x,value,error?]]; rules: horizontal lines [value,label]
function chart(title,series,rules,unit=T('Partie','Game')){
  const box=el('div'),h=el('h4',title);box.append(h);
  if(series.length<2){box.append(el('p',T('Noch nicht verfügbar (zu wenige Zwischenstände).','Not available yet (too few intermediate results).'),'tiny'));return box}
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
  const end=el('div',null,'ends');end.append(el('span',`${unit} ${first}`),el('span',rules.map(r=>r[1]+' '+num(r[0],2)).join(' · ')),el('span',`${unit} ${last}: ${num(series[series.length-1][1],2)}`));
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
  for(const [label,v] of items){const b=el('i');b.style.width=(v/max*100)+'%';const track=el('span');track.append(b);box.append(el('span',label),track,el('span',v.toLocaleString(LOCALE)))}
  return box;
}

function codeLink(run){
  const hand=explain(run).code,c=hand??run.code,hex=/^[0-9a-f]{7,40}$/;
  if(!c||!hex.test(c.base)||!hex.test(c.new))return el('p',T('Geprüfter Code (Commit): nicht verfügbar, beim Lauf nicht gespeichert.','Tested code (commit): not available, not stored with the run.'),'tiny');
  const p=el('p',T('Geprüfter Code: ','Tested code: ')),a=el('a',T(`Vergleich ${c.base.slice(0,7)} → ${c.new.slice(0,7)} auf GitHub`,`Compare ${c.base.slice(0,7)} → ${c.new.slice(0,7)} on GitHub`));
  a.href=`https://github.com/silitho/SiCE/compare/${c.base}...${c.new}`;a.target='_blank';a.rel='noopener';
  p.append(a,el('span',hand?T(' (Commits von Hand hinterlegt)',' (commits entered by hand)'):T(` (Stand der Arbeitsordner beim Start${c.dirty?', mit nicht übernommenen Änderungen':''})`,` (state of the working folders at the start${c.dirty?', with uncommitted changes':''})`),'tiny'));return p;
}

function more(run){
  const d=el('details'),key=run.id;d.open=open.has(key);
  d.append(el('summary',T('Mehr Zahlen: Tempo, Partiepaare, Verlauf, Bedingungen, Aufschlüsselung','More figures: speed, game pairs, course, conditions, breakdown')));
  const fill=()=>{
    if(d.children.length>1)return;
    const s=run.stats,pace=run.pace??{},b=run.breakdown;
    const dl=el('dl',null,'nums');
    const left=pace.remaining_minutes!=null?(pace.at_latest?T('spätestens ','at the latest '):'')+duration(pace.remaining_minutes):null;
    for(const [k,v] of [[T('Partien je Minute','Games per minute'),pace.per_minute==null?T('nicht verfügbar','not available'):num(pace.per_minute)],
      [run.sprt?T('Ende spätestens (Partiegrenze)','End at the latest (game limit)'):T('Voraussichtliches Ende','Expected end'),pace.end?new Date(pace.end*1000).toLocaleString(LOCALE,{weekday:'short',hour:'2-digit',minute:'2-digit'}):run.running?T('nicht verfügbar','not available'):'–'],
      [T('Restzeit','Time left'),left??(run.running?T('nicht verfügbar','not available'):'–')],
      [T('LOS (Wahrsch. besser)','LOS (likely better)'),s.los==null?'–':num(s.los)+' %'],[T('Remisquote','Draw ratio'),s.draw_ratio==null?'–':num(s.draw_ratio)+' %']]){const c=el('div');c.append(el('dt',k),el('dd',v));dl.append(c)}
    d.append(dl);
    if(pace.basis)d.append(el('p',T('Tempo berechnet aus: ','Speed calculated from: ')+pace.basis+'.','tiny'));
    d.append(el('h4',T(`Partiepaare aus Sicht von „${run.engines[0]??'?'}“ (${s.pairs})`,`Game pairs seen from "${run.engines[0]??'?'}" (${s.pairs})`)),
      bars(T(['0 Punkte (zweimal verloren)','½ Punkt','1 Punkt','1½ Punkte','2 Punkte (zweimal gewonnen)'],['0 points (lost twice)','½ point','1 point','1½ points','2 points (won twice)']).map((l,i)=>[l,s.penta[i]])));
    d.append(chart(T('Elo-Verlauf (mit 95-%-Bereich)','Elo over time (with 95 % range)'),run.history.elo,[[0,T('Null','Zero')]]));
    if(run.sprt)d.append(chart(T('LLR-Verlauf','LLR over time'),run.history.llr,[[run.sprt.upper,T('angenommen','accepted')],[run.sprt.lower,T('abgelehnt','rejected')]]));
    if(run.search?.length){
      d.append(el('h4',T('Suche je Version','Search by version')),table(T(['Programm','Tiefe je Zug','Zeit je Zug','Knoten je Sekunde','Züge'],['Program','Depth per move','Time per move','Nodes per second','Moves']),run.search.map(e=>[e.engine,num(e.depth),num(e.time,2)+' s',e.nps==null?'–':rate(e.nps).replace(T(' Knoten/s',' nodes/s'),''),e.moves.toLocaleString(LOCALE)])),
        el('p',T('Mittel über alle beendeten Partien dieses Tests, ohne Buchzüge.','Mean over all finished games of this test, without book moves.'),'tiny'));
    }
    d.append(el('h4',T('Testbedingungen','Test conditions')),run.conditions.length?table(['',''],run.conditions):el('p',T('Nicht gespeichert.','Not stored.')),codeLink(run));
    d.append(el('h4',T(`Nach Farbe („${b.engine??'?'}“)`,`By colour ("${b.engine??'?'}")`)),table(T(['Farbe','Siege','Remis','Niederlagen','Punkte'],['Colour','Wins','Draws','Losses','Score']),['white','black'].map(c=>{const [w,dr,l]=b.color[c],n=w+dr+l;return[c==='white'?T('Weiß','White'):T('Schwarz','Black'),w,dr,l,n?num((w+dr/2)/n*100)+' %':'–']})));
    d.append(el('h4',T('Nach Eröffnung','By opening')));
    if(b.openings){d.append(table(T(['Eröffnung','Partien','Punkte'],['Opening','Games','Score']),b.openings.map(o=>[o.name,o.games,num(o.score)+' %'])));d.append(el('p',T(`Die häufigsten ${b.openings.length} von ${b.openings_total} Eröffnungen.`,`The ${b.openings.length} most frequent of ${b.openings_total} openings.`),'tiny'))}
    else d.append(el('p',T('Die Partien dieses Laufs enthalten keine Eröffnungsnamen. Ungefähre Namen stehen unten in der Eröffnungsbilanz.','The games of this run have no opening names. Approximate names are listed below under the opening balance.'),'tiny'));
    if(b.pairs?.length)d.append(el('h4',T('Ausgang der Partiepaare (gleiche Stellung, Farben getauscht)','Outcome of the game pairs (same position, colours swapped)')),bars(b.pairs));
    const c=run.clock_use;
    if(c?.engines.length)d.append(el('h4',T('Zeit je Zug nach Zugnummer','Time per move by move number')),table([T('Züge','Moves'),...c.engines.map(e=>e.engine)],c.phases.map((p,i)=>[p,...c.engines.map(e=>e.seconds[i]==null?'–':num(e.seconds[i],2)+' s')])));
    if(b.how?.length)d.append(el('h4',T('Wie die Partien endeten','How the games ended')),bars(b.how));
    d.append(el('h4',T('Partielänge (Züge)','Game length (moves)')));
    if(b.length)d.append(el('p',T(`Im Mittel ${num(b.length.mean)}, kürzeste ${b.length.min}, längste ${b.length.max}.`,`Mean ${num(b.length.mean)}, shortest ${b.length.min}, longest ${b.length.max}.`)),bars(b.length.bins));
  };
  if(d.open)fill();
  d.ontoggle=()=>{if(d.open){open.add(key);fill()}else open.delete(key)};
  return d;
}

function machine(){
  const m=state.machine,box=$('machine');if(!m)return;
  const dl=el('dl',null,'nums'),gb=v=>num(v/2**30);
  for(const [k,v] of [[T('Auslastung (1 / 5 / 15 min)','Load (1 / 5 / 15 min)'),m.load.map(x=>num(x)).join(' / ')],[T('Kerne','Cores'),m.cores.fast?T(`${m.cores.fast} schnelle + ${m.cores.slow} sparsame`,`${m.cores.fast} performance + ${m.cores.slow} efficiency`):m.cores.all],[T('Arbeitsspeicher','Memory'),m.memory.used?`${gb(m.memory.used)} ${T('von','of')} ${gb(m.memory.total)} GB`:T('nicht verfügbar','not available')]]){const c=el('div');c.append(el('dt',k),el('dd',v));dl.append(c)}
  box.replaceChildren(dl,el('h4',T('Rechenzeit (100 % = ein Kern)','CPU time (100 % = one core)')),m.cpu?bars(m.cpu.map(c=>[c.what,c.percent])):el('p',T('Wird in einigen Sekunden gemessen.','Measured in a few seconds.'),'tiny'));
  if(m.cpu)box.append(el('p',T(`Mittel der letzten ${m.cpu_seconds} Sekunden.`,`Mean of the last ${m.cpu_seconds} seconds.`),'tiny'));
  if(m.measuring)box.append(el('p',T('Gerade läuft eine Tempomessung. Das Archiv wird so lange nicht neu berechnet.','A speed measurement is running. The archive is not recalculated during it.'),'strong'));
}

let shownRun=null;
async function loadArchive(){
  const b=$('loadarchive'),box=$('archive');b.disabled=true;b.textContent=T('Lade …','Loading …');
  try{
    const {runs}=await(await fetch(api('archive'))).json();
    const rows=runs.map(r=>{
      const open=el('button',r.title??r.id,'link');open.type='button';open.onclick=()=>openRun(r.id);
      const date=new Date(r.changed*1000).toLocaleDateString(LOCALE);
      if(r.pending)return[date,r.id,T('wird nach der Tempomessung berechnet','calculated after the speed measurement'),'','',''];
      const s=r.stats,llr=r.sprt?.llr;
      return[date,open,String(s.games),`${s.wins} / ${s.draws} / ${s.losses}`,s.elo==null?'–':`${signed(s.elo)} ± ${num(s.error)}`,
        /spsa/i.test(r.id)?T('Abstimmung (SPSA)','Tuning (SPSA)'):!r.sprt?T('kein SPRT','no SPRT'):llr==null?T('SPRT ohne LLR','SPRT without LLR'):llr>=r.sprt.upper?T('angenommen','accepted'):llr<=r.sprt.lower?T('abgelehnt','rejected'):T('ohne Entscheidung','no decision')];
    });
    box.replaceChildren(table(T(['Letzte Partie','Test','Partien','S / R / N','Elo','Ergebnis'],['Latest game','Test','Games','W / D / L','Elo','Result']),rows),el('p',T('Alle Tests, deren Partien noch im Testordner liegen. Gelöschte Ordner sind nicht verfügbar. Bei Parameter-Abstimmungen (SPSA) sagt Elo nichts über eine Änderung.','All tests whose games are still in the test folder. Deleted folders are not available. For parameter tunings (SPSA) Elo says nothing about a change.'),'tiny'));
    b.textContent=T('Archiv neu laden','Reload archive');
  }catch(e){b.textContent=T('Archiv laden (letzter Versuch fehlgeschlagen)','Load archive (last attempt failed)')}
  b.disabled=false;
}
async function openRun(id){
  const r=await fetch(api('run','id='+encodeURIComponent(id)));if(!r.ok)return;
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
  node.children[0].textContent=name??'';node.children[1].textContent=[colour==='white'?T('Weiß','White'):T('Schwarz','Black'),extra].filter(Boolean).join(' · ');node.children[2].textContent=clock(time);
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

const reasons=T({mate:'Matt',resign:'Aufgabe',outoftime:'Zeit abgelaufen',timeout:'Partie verlassen',stalemate:'Patt',draw:'Remis',aborted:'abgebrochen'},{mate:'mate',resign:'resignation',outoftime:'out of time',timeout:'left the game',stalemate:'stalemate',draw:'draw',aborted:'aborted'});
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
  if(!g){s.textContent=T('Zurzeit ist keine Partie im Protokoll des Bots.','There is no game in the log of the bot at the moment.');s.classList.remove('on');board($('lboard'),START);return}
  const last=g.plies[g.plies.length-1];
  board($('lboard'),last.fen,last.lm,g.sice==='black');clocks();$('lmaterial').textContent=material(last.fen);
  s.classList.toggle('on',!g.over);
  const result=g.winner?(g.winner==='white'?'1-0':'0-1'):g.status==='aborted'?'':'½-½';
  s.textContent=g.over?`${T('Letzte Partie','Last game')}: ${result} (${reasons[g.status]??g.status??T('beendet','finished')})`:T('SiCE spielt gerade','SiCE is playing');
  const kind={bullet:'Bullet',blitz:'Blitz',rapid:T('Schnellschach','Rapid')}[g.speed]??g.speed??'';
  $('botinfo').textContent=`${kind} ${g.tc[0]/60}+${g.tc[1]} · ${g.rated?T('gewertet','rated'):T('ungewertet','unrated')} · ${T('letzter Zug','last move')}: ${last.san??T('noch keiner','none yet')}`;
  const i=g.search??{},ev=i.evaluation;
  const fields=[[T(`Bewertung (aus Sicht von SiCE)`,`Score (seen from SiCE)`),ev==null?null:ev.startsWith('#')?T('Matt ','Mate ')+ev.slice(1):signed(+ev,2)],[T('Suchtiefe','Depth'),i.depth],[T('Knoten','Nodes'),i.nodes],[T('Knoten je Sekunde','Nodes per second'),i.speed?.replace('nps','')]];
  $('search').replaceChildren(...fields.map(([k,v])=>{const d=el('div');d.append(el('dt',k),el('dd',v??'–'));return d}));
  $('pv').textContent=i.pv?T('Erwartete Zugfolge: ','Expected line: ')+i.pv:'';
  curve($('botcurve'),g.curve,g.plies.length-1);
  moveList($('botmoves'),g.plies);
}

function explain(run){
  const entry=state.queue?.items?.find(q=>q.folder&&(run.id===q.folder||run.id.startsWith(q.folder+'/')));
  if(entry)return entry;
  if(run.title)return{title:run.title,text:run.text??''};
  if(run.sprt)return{title:run.id.split('/').pop(),text:run.new===run.base?T(`Geprüft wird eine Änderung: das neue Programm („new“) gegen das Vergleichsprogramm („base“), beide melden sich als ${run.new}.`,`A change is tested: the new program ("new") against the base program ("base"), both report as ${run.new}.`):T(`Geprüft wird, ob „${run.new}“ stärker ist als „${run.base}“.`,`Tests whether "${run.new}" is stronger than "${run.base}".`)};
  return{title:run.id,text:T(`Vergleich „${run.engines.join('“ gegen „')}“. Keine Beschreibung hinterlegt.`,`"${run.engines.join('" against "')}". No description stored.`)};
}
function verdict(run){
  const s=run.stats,p=run.sprt,a=run.engines[0];
  if(/spsa/i.test(run.id))return T('Parameter-Abstimmung (SPSA): Die Partien vergleichen keine feste Änderung.','Parameter tuning (SPSA): the games do not compare a fixed change.');
  if(p){
    if(p.llr!=null&&p.llr>=p.upper)return T(`Entschieden: Die Änderung ist angenommen (mehr als ${signed(p.elo0,0)} Elo).`,`Decided: the change is accepted (more than ${signed(p.elo0,0)} Elo).`);
    if(p.llr!=null&&p.llr<=p.lower)return T(`Entschieden: Die Änderung ist abgelehnt (kein Hinweis auf ${signed(p.elo1,0)} Elo).`,`Decided: the change is rejected (no sign of ${signed(p.elo1,0)} Elo).`);
    return run.running?T('Noch nicht entschieden, der Test läuft weiter.','Not decided yet, the test goes on.'):T('Ohne Entscheidung beendet oder angehalten.','Ended or stopped without a decision.');
  }
  const state_=run.running?T('Zwischenstand','So far'):T('Endstand','Final');
  if(s.elo==null)return T(`${state_}: noch zu wenige Partien.`,`${state_}: too few games so far.`);
  if(Math.abs(s.elo)>s.error)return T(`${state_}: „${a}“ ist ${s.elo>0?'stärker':'schwächer'}; der Abstand ist größer als die Unsicherheit. Feste Partienzahl, kein SPRT.`,`${state_}: "${a}" is ${s.elo>0?'stronger':'weaker'}; the gap is larger than the uncertainty. Fixed number of games, no SPRT.`);
  return T(`${state_}: noch kein sicherer Unterschied. Feste Partienzahl, kein SPRT.`,`${state_}: no clear difference yet. Fixed number of games, no SPRT.`);
}
const value=s=>s.mate!=null?T('Matt in ','mate in ')+Math.abs(s.mate)+(s.mate<0?T(' (gegen sich)',' (against itself)'):''):s.score!=null?signed(s.score,2):'–';
const rate=v=>v==null?'':v>=1e6?num(v/1e6)+T(' Mio. Knoten/s',' M nodes/s'):num(v/1e3,0)+T(' Tsd. Knoten/s',' k nodes/s');
function liveGame(g){
  const card=el('div',null,'game'),svg=document.createElementNS('http://www.w3.org/2000/svg','svg');
  svg.setAttribute('class','board');svg.setAttribute('viewBox','0 0 800 800');svg.setAttribute('role','img');svg.setAttribute('aria-label',T('Brett der Partie ','Board of game ')+g.number);
  board(svg,g.fen,g.lm);
  const bar=(colour,name)=>{
    const c=colour[0],node=el('div',null,'pl');node.append(el('b'),el('span'),el('time'));
    let t=g.clock[c];const turn=g.clock.turn===c;
    if(turn&&g.clock.age!=null&&t!=null)t=Math.max(0,t-g.clock.age-(Date.now()-got)/1000);
    player(node,colour,name,null,t,turn);return node;
  };
  card.append(el('p',`${T('Partie','Game')} ${g.number}${g.san?' · '+Math.ceil(g.plies/2)+(g.plies%2?'. ':'… ')+g.san:''}`,'strong'),bar('black',g.black),svg,bar('white',g.white),el('p',material(g.fen),'tiny'));
  for(const [c,label] of [['w',T('Weiß','White')],['b',T('Schwarz','Black')]]){
    const s=g.search[c];if(!s)continue;
    card.append(el('p',`${label}: ${value(s)} · ${T('Tiefe','depth')} ${s.depth??'–'}${s.nps?' · '+rate(s.nps):''}`,'line'));
    if(s.pv)card.append(el('p',s.pv,'pv'));
  }
  const chart=document.createElementNS('http://www.w3.org/2000/svg','svg');
  chart.setAttribute('class','curve');chart.setAttribute('viewBox','0 0 600 160');chart.setAttribute('preserveAspectRatio','none');
  curve(chart,g.curve,g.plies);card.append(chart);return card;
}
// From the drift of the LLR so far; only a rough guide, the LLR is a random walk
function forecast(run){
  const p=run.sprt,n=run.stats.games,llr=p?.llr,rate=run.pace?.per_minute;
  if(!run.running||llr==null||llr>=p.upper||llr<=p.lower)return null;
  if(n<200||Math.abs(llr)<0.3)return el('p',T('Voraussichtliches Ende: noch nicht abschätzbar, die Richtung ist zu unklar.','Expected end: cannot be estimated yet, the direction is too unclear.'),'tiny');
  const bound=llr>0?p.upper:p.lower,total=Math.round(n*bound/llr),word=llr>0?T('Annahme','acceptance'):T('Ablehnung','rejection');
  if(run.total&&total>run.total)return el('p',T(`Hochrechnung: Geht es so weiter, fällt bis zur Partiegrenze (${run.total}) keine Entscheidung.`,`Forecast: at this rate there is no decision up to the game limit (${run.total}).`));
  const minutes=rate?Math.round((total-n)/rate):null;
  const games_=(Math.round(total/100)*100).toLocaleString(LOCALE);return el('p',T(`Hochrechnung: ${word} nach etwa ${games_} Partien${minutes==null?'':`, also in etwa ${duration(minutes)}`}. Grob, kann sich noch stark ändern.`,`Projection: ${word} after about ${games_} games${minutes==null?'':`, that is in about ${duration(minutes)}`}. Rough, may still change a lot.`));
}
function strikes(run){
  if(!run.striking?.length)return null;
  const d=el('details'),key=run.id+' auffällig';d.open=open.has(key);d.ontoggle=()=>d.open?open.add(key):open.delete(key);
  d.append(el('summary',T(`Auffällige Partien (${run.striking.length})`,`Striking games (${run.striking.length})`)));
  const ul=el('ul',null,'strikes');
  for(const s of run.striking){
    const li=el('li'),b=el('button',`${T('Partie','Game')} ${s.n+1}: ${s.white} – ${s.black} ${s.result}`,'link');b.type='button';
    b.onclick=()=>show_game(run.id,s.n,s.ply);
    li.append(b,el('span',' '+s.why+` (${T('Zug','move')} ${Math.ceil(s.ply/2)})`));ul.append(li);
  }
  d.append(ul);return d;
}
async function show_game(id,n,ply){
  sources();$('source').value=id;games(true);
  const sel=$('pick');
  if(![...sel.options].some(o=>o.value===String(n)))sel.add(new Option(`${T('Partie','Game')} ${n+1}`,n));
  sel.value=n;await load();if(game){go(ply)}$('replay').scrollIntoView();
}
function runCard(run){
    const e=explain(run),s=run.stats,d=el('article',null,'run'),h=el('h3',e.title);
    h.append(el('span',run.running?T('läuft','running'):T('beendet/angehalten','ended/stopped'),'badge'+(run.running?'':' off')));
    d.append(h,el('p',e.text),el('p',verdict(run),'strong'));
    const dl=el('dl',null,'nums'),a=run.engines[0]??'?';
    for(const [k,v] of [[T('Partien','Games'),s.games+(run.total?' / '+run.total:'')],[T(`Siege „${a}“`,`Wins "${a}"`),s.wins],[T('Remis','Draws'),s.draws],[T('Niederlagen','Losses'),s.losses],['Elo (95 %)',s.elo==null?'–':`${signed(s.elo)} ± ${num(s.error)}`],['nElo (95 %)',s.nelo==null?'–':`${signed(s.nelo)} ± ${num(s.nelo_error)}`]]){const c=el('div');c.append(el('dt',k),el('dd',v));dl.append(c)}
    d.append(dl);
    const warn=warnings(run);if(warn)d.append(warn);
    const p=run.sprt;
    if(p){
      const bar=el('div',null,'llr'),fill=el('i'),v=p.llr??0,share=Math.max(-1,Math.min(1,v/(v<0?-p.lower:p.upper)))*50;
      fill.style.left=(share<0?50+share:50)+'%';fill.style.width=Math.abs(share)+'%';bar.append(fill,el('b'));
      const ends=el('div',null,'ends');ends.append(el('span',T('abgelehnt ','rejected ')+num(p.lower,2)),el('span','LLR '+(p.llr==null?T('noch keiner','none yet'):num(p.llr,2))),el('span',T('angenommen ','accepted ')+num(p.upper,2)));
      d.append(bar,ends);
    }
    const guess=p&&forecast(run);if(guess)d.append(guess);
    if(run.running){
      d.append(el('p',T(`Laufende Partien (${run.live.length}):`,`Games in progress (${run.live.length}):`)));
      const shown=run.live.filter(g=>g.fen),hidden=run.live.filter(g=>!g.fen);
      if(shown.length){const grid=el('div',null,'games');for(const g of shown)grid.append(liveGame(g));
        d.append(grid,el('p',T('Bewertung aus Sicht der jeweiligen Seite, Kurve: oben gut für Weiß. Die Bretter werden etwa alle 3 Sekunden erneuert.','Score seen from the side to which it belongs; curve: up is good for White. The boards renew about every 3 seconds.'),'tiny'))}
      if(hidden.length){const ul=el('ul',null,'boards');
        for(const g of hidden)ul.append(el('li',`${T('Partie','Game')} ${g.number}: ${g.white} – ${g.black}`));
        d.append(ul,el('p',T('Brett, Uhren und Bewertung dieser Partien sind nicht verfügbar: Der Lauf wurde ohne Live-Protokoll gestartet.','Board, clocks and score of these games are not available: the run was started without a live log.'),'tiny'))}
    }
    const notable=strikes(run);if(notable)d.append(notable);
    d.append(more(run));
    const dl_pgn=el('p',null,'tiny');dl_pgn.append(pgnLink(run.id,null,T('Alle Partien dieses Tests als PGN herunterladen','Download all games of this test as PGN')));d.append(dl_pgn);
    if(run.finished.length){const b=el('button',T('Letzte beendete Partie ansehen','Show the last finished game'),'btn');b.type='button';b.onclick=()=>{$('source').value=run.id;games();$('replay').scrollIntoView()};d.append(el('p'),b)}
    return d;
}
const openTunings=new Set();let tuned='';
function tunings(){
  const list=state.tuning??[];$('tuningsec').hidden=!list.length;
  const key=JSON.stringify(list);if(key===tuned)return;tuned=key;
  $('tuning').replaceChildren(...list.map(t=>{
    const card=el('article',null,'run'),h=el('h3',t.id.split('/').pop());
    h.append(el('span',t.running?T('läuft','running'):T('beendet/angehalten','ended/stopped'),'badge'+(t.running?'':' off')));
    card.append(h,el('p',T(`Iteration ${t.iteration} von ${t.total}${t.remaining_minutes!=null?' · noch etwa '+duration(t.remaining_minutes):''}. Jeder Wert ist eine Einstellung der Suche; die gestrichelte Linie zeigt den Anfangswert.`,`Iteration ${t.iteration} of ${t.total}${t.remaining_minutes!=null?' · about '+duration(t.remaining_minutes)+' left':''}. Each value is a setting of the search; the dashed line shows the start value.`)));
    const d=el('details');d.open=openTunings.has(t.id);d.ontoggle=()=>d.open?openTunings.add(t.id):openTunings.delete(t.id);
    d.append(el('summary',T(`Verlauf der ${t.params.length} Parameter`,`Course of the ${t.params.length} parameters`)));
    const grid=el('div',null,'params');
    for(const p of t.params)grid.append(chart(`${p.name}: ${num(p.start)} → ${num(p.now)}`,p.points,[[p.start,'Start']],'Iteration'));
    d.append(grid);card.append(d);return card;
  }));
}
let progressed='';
function rating(){
  const r=state.ratings;if(!r)return[];
  return[el('h3',T('Rangliste (Ordo)','Rating list (Ordo)')),
    table(T(['Platz','Programm','Elo','± (95 %)','Partien','Punkte'],['Rank','Program','Elo','± (95 %)','Games','Score']),r.players.map((p,i)=>[i+1,p.name,signed(p.rating,0),p.error==null?T('Bezugspunkt','anchor'):num(p.error,0),p.games.toLocaleString(LOCALE),num(p.percent)+' %'])),
    el('p',T(`Berechnet aus allen gespeicherten Partien, „${r.anchor}“ ist auf 0 gesetzt. Stand ${when(r.time)}.${r.left_out?` Nicht dabei: ${r.left_out} Programme ohne vergleichbare Ergebnisse.`:''} Die Tests liefen mit verschiedenen Bedenkzeiten, die Abstände sind deshalb nur ein grober Vergleich. In Klammern steht der Code-Stand oder die Kennung des Programms.`,`Calculated from all stored games, "${r.anchor}" is set to 0. As of ${when(r.time)}.${r.left_out?` Left out: ${r.left_out} programs without comparable results.`:''} The tests ran with different time controls, so the gaps are only a rough comparison. The code state or the program's identifier is given in brackets.`),'tiny')];
}
function progress(){
  const rows=state.progress??[];$('progresssec').hidden=!rows.length&&!state.ratings;
  const key=JSON.stringify([rows,state.ratings]);if(key===progressed)return;progressed=key;
  let sum=0;const curve=[[0,0]];
  for(const r of rows)if(r.verdict==='angenommen'){sum+=r.elo;curve.push([curve.length,Math.round(sum*10)/10])}
  const word=r=>r.verdict?T(r.verdict,{angenommen:'accepted',abgelehnt:'rejected'}[r.verdict]):T('ohne Entscheidung','no decision');
  $('progress').replaceChildren(
    el('p',T(`${rows.length} SPRT-Tests gespeichert, ${curve.length-1} davon angenommen. Zusammengezählt: etwa ${signed(sum,0)} Elo.`,`${rows.length} SPRT tests stored, ${curve.length-1} of them accepted. Added up: about ${signed(sum,0)} Elo.`),'strong'),
    ...(curve.length>1?[chart(T('Summe der angenommenen Änderungen (Elo)','Sum of accepted changes (Elo)'),curve,[[0,T('Null','Zero')]],T('Änderung','Change'))]:[]),
    table(T(['Letzte Partie','Test','Partien','Elo (95 %)','Ergebnis'],['Latest game','Test','Games','Elo (95 %)','Result']),[...rows].reverse().map(r=>[new Date(r.date*1000).toLocaleDateString(LOCALE),r.title??r.id,String(r.games),`${signed(r.elo)} ± ${num(r.error)}`,word(r)])),
    el('p',T('Die Summe ist eine Obergrenze: Ein bestandener SPRT überschätzt den Gewinn meist, und gegen die eigene Vorversion fallen die Werte höher aus als gegen fremde Programme. Gezählt sind nur Tests, deren Ordner noch da sind.','The sum is an upper limit: a passed SPRT usually overstates the gain, and against the previous version the figures are higher than against other programs. Only tests whose folders are still there are counted.'),'tiny'),...rating());
}
function events(){
  const list=state.events??[];$('eventsec').hidden=!list.length;
  $('events').replaceChildren(...list.map(e=>el('li',when(e.time)+': '+e.text)));
}
let balanced='';
function balance(){
  const b=state.balance;$('balancesec').hidden=!b;
  const key=JSON.stringify(b);if(!b||key===balanced)return;balanced=key;
  const cards=(title,rows,none)=>{
    const out=[el('h3',title)];if(!rows.length)return[...out,el('p',none,'tiny')];
    const grid=el('div',null,'games small');
    for(const r of rows){const card=el('div',null,'game'),svg=document.createElementNS('http://www.w3.org/2000/svg','svg');
      svg.setAttribute('class','board');svg.setAttribute('viewBox','0 0 800 800');svg.setAttribute('role','img');svg.setAttribute('aria-label',r.name);board(svg,r.fen);
      card.append(el('p',r.name,'strong'),svg,el('p',T(`${r.games} Partien: ${r.white} × Weiß, ${r.draws} × Remis, ${r.black} × Schwarz · ${r.fen.split(' ')[1]==='w'?'Weiß':'Schwarz'} am Zug`,`${r.games} games: ${r.white} × White, ${r.draws} × draw, ${r.black} × Black · ${r.fen.split(' ')[1]==='w'?'White':'Black'} to move`),'tiny'));grid.append(card)}
    return[...out,grid];
  };
  $('balance').replaceChildren(
    el('p',T(`${b.games.toLocaleString(LOCALE)} Partien aus ${b.positions.toLocaleString(LOCALE)} Startstellungen, davon ${b.often.toLocaleString(LOCALE)} mit mindestens ${b.enough} Partien.`,`${b.games.toLocaleString(LOCALE)} games from ${b.positions.toLocaleString(LOCALE)} start positions, ${b.often.toLocaleString(LOCALE)} of them with at least ${b.enough} games.`)),
    ...cards(T('Fast nur Remis','Almost only draws'),b.drawish,T('Keine Stellung mit genug Partien ist fast nur Remis.','No position with enough games is almost only drawn.')),
    ...cards(T('Einseitig','One-sided'),b.onesided,T('Keine Stellung mit genug Partien ist deutlich einseitig.','No position with enough games is clearly one-sided.')),
    el('h3',T('Nach Eröffnung (ungefähr)','By opening (approximate)')),
    table(T(['Eröffnung','Partien','Remis','Punkte für Weiß'],['Opening','Games','Draws','Score for White']),b.families.map(f=>[f.name,f.games.toLocaleString(LOCALE),num(f.draw)+' %',num(f.white)+' %'])),
    el('p',T('„ähnlich …“ ist die nächstliegende bekannte Stellung (höchstens drei Figuren stehen anders), sonst beschreibt der Name nur den Bauernaufbau.','"like …" is the nearest known position (at most three pieces stand differently), otherwise the name only describes the pawn structure.'),'tiny'));
}
// Thinking time per ply: White above the line, Black below
function times(svg,plies,mark){
  const max=Math.max(0.001,...plies.map(p=>p.time??0)),w=600/Math.max(1,plies.length-1);
  svg.innerHTML=`<line x1="0" x2="600" y1="80" y2="80"/>`+plies.map((p,i)=>{if(!i||p.time==null)return'';const h=p.time/max*78,up=p.fen.split(' ')[1]==='b';
    return`<rect x="${((i-1)*w).toFixed(1)}" y="${(up?80-h:80).toFixed(1)}" width="${Math.max(1,w-1).toFixed(1)}" height="${h.toFixed(1)}" class="${i===mark?'at':''}"/>`}).join('');
}
// Big screen: one game large, the next one every 20 seconds
let bigAt=0,bigSince=0,bigKey='';
const bigGames=()=>[...state.runs.filter(r=>r.running).flatMap(r=>r.live.filter(g=>g.fen).map(g=>({run:r,g}))),...(state.bot&&!state.bot.over?[{bot:state.bot}]:[])];
function big(){
  if($('big').hidden||!state)return;
  const list=bigGames(),box=$('bigbox');
  if(!list.length){$('bigtitle').textContent=T('Zurzeit läuft keine Partie mit Live-Brett.','No game with a live board is running at the moment.');box.replaceChildren();bigKey='';return}
  const hold=$('bighold').getAttribute('aria-pressed')==='true';
  if(!hold&&Date.now()-bigSince>20000){bigAt++;bigSince=Date.now()}
  let item=list[bigAt%list.length];
  if(hold)item=list.find(x=>keyOf(x)===bigKey)??item;
  bigKey=keyOf(item);
  if(item.run){$('bigtitle').textContent=explain(item.run).title;box.replaceChildren(liveGame(item.g));return}
  const b=item.bot,last=b.plies[b.plies.length-1],flip=b.sice==='black',card=el('div',null,'game'),svg=document.createElementNS('http://www.w3.org/2000/svg','svg');
  svg.setAttribute('class','board');svg.setAttribute('viewBox','0 0 800 800');board(svg,last.fen,last.lm,flip);
  const bar=colour=>{const c=colour[0],node=el('div',null,'pl');node.append(el('b'),el('span'),el('time'));
    const turn=last.fen.split(' ')[1]===c;let t=b.clock[c];if(turn&&b.plies.length>2)t=Math.max(0,t-b.clock.age-(Date.now()-got)/1000);
    player(node,colour,b.players[colour].name??'?',b.players[colour].rating,t,turn);return node};
  card.append(el('p',last.san?T('Letzter Zug: ','Last move: ')+last.san:T('Partie beginnt','Game starting'),'strong'),bar(flip?'white':'black'),svg,bar(flip?'black':'white'),el('p',material(last.fen),'tiny'));
  $('bigtitle').textContent=T('Lichess-Bot','Lichess bot');box.replaceChildren(card);
}
const keyOf=x=>x.run?x.run.id+' '+x.g.number:'bot';
function bigShow(on){
  $('big').hidden=!on;document.body.style.overflow=on?'hidden':'';
  if(on){bigSince=Date.now();$('big').requestFullscreen?.().catch(()=>{});big()}else if(document.fullscreenElement)document.exitFullscreen();
}
function runs(){
  const box=$('runs'),y=scrollY;box.replaceChildren();
  if(!state.runs.length){box.append(el('p',T('Zurzeit keine Testpartien der letzten drei Tage gefunden.','No test games from the last three days found at the moment.')));return}
  for(const run of state.runs)box.append(runCard(run));
  if(scrollY!==y)scrollTo(0,y);
}
const when=t=>t==null?null:new Date(t*1000).toLocaleString(LOCALE,{timeZone:'Europe/Berlin',weekday:'short',day:'2-digit',month:'2-digit',hour:'2-digit',minute:'2-digit'})+T(' Uhr','');
const span=m=>{if(m==null)return null;if(m<90)return m+T(' Min.',' min');const h=Math.floor(m/60),r=m%60;return h<48?T(`${h} Std. ${r} Min.`,`${h} h ${r} min`):T(`${Math.floor(h/24)} Tage ${h%24} Std.`,`${Math.floor(h/24)} days ${h%24} h`)};
function facts(pairs){
  const dl=el('dl',null,'nums');
  for(const [k,v] of pairs){const c=el('div');c.append(el('dt',k),el('dd',v??T('offen','open')));dl.append(c)}
  return dl;
}
// One colour per queue position; finished tests are grey
const SHADES=['#2a78d6','#1baf7a','#eda100','#008300','#4a3aa7','#e34948','#e87ba4','#eb6834'];
function timeline(q){
  const parts=q.items.map((item,i)=>({item,n:i+1,min:item.total_minutes,done:item.state.includes('erledigt'),colour:SHADES[i%SHADES.length]})).filter(p=>p.min>0);
  if(!parts.length)return[];
  const sum=parts.reduce((a,p)=>a+p.min,0),bar=el('div',null,'timeline'),key=el('ul',null,'timekey'),late=q.total.at_latest;
  bar.setAttribute('role','img');bar.setAttribute('aria-label',T('Zeitanteile der Warteschlange, Einzelwerte in der Liste darunter','Shares of time in the queue, single values in the list below'));
  for(const p of parts){
    const share=p.min/sum*100,percent=share<1?T('unter 1 %','under 1 %'):Math.round(share)+' %';
    const seg=el('span',share>=4?p.n:'');seg.style.flexGrow=p.min;seg.style.background=p.done?'#8a949a':p.colour;
    seg.title=`${p.n}. ${p.item.title}: ${span(p.min)} (${percent})`;
    if(p.item.state==='läuft'&&p.item.remaining_minutes!=null){const gone=el('i');gone.style.width=Math.max(0,Math.min(100,(1-p.item.remaining_minutes/p.min)*100))+'%';seg.append(gone)}
    bar.append(seg);
    const li=el('li'),dot=el('i',p.n);dot.style.background=seg.style.background;
    li.append(dot,el('span',p.item.title),el('b',`${span(p.min)} · ${percent}`));key.append(li);
  }
  const ends=el('div',null,'timeends');
  ends.append(el('span',parts[0].item.start?T('Beginn ','Start ')+when(parts[0].item.start):''),
    el('span',q.total.end?T(`Ende ${late?'spätestens ':''}${when(q.total.end)}`,`End ${late?'at the latest ':''}${when(q.total.end)}`):T('Ende offen','End open')));
  const missing=q.items.length-parts.length;
  return[bar,ends,key,el('p',T(`Die Breite zeigt den Anteil an der gesamten Dauer${late?', bei SPRT-Tests bis zur Partiegrenze':''}. Beim laufenden Test ist der erledigte Teil abgedunkelt.${missing?` Ohne belegbare Dauer und deshalb nicht im Balken: ${missing}.`:''}`,`The width shows the share of the total duration${late?', for SPRT tests up to the game limit':''}. In the running test the finished part is darkened.${missing?` Without a known duration and therefore not in the bar: ${missing}.`:''}`),'tiny')];
}
function queue(){
  const q=state.queue,ol=$('queue'),sum=$('queuesum');ol.replaceChildren();sum.replaceChildren();
  if(!q){ol.append(el('li',T('Keine Warteschlange hinterlegt.','No queue stored.')));return}
  const all=q.total,pre=(flag,word,v)=>v==null?null:(flag?word+' ':'')+v;
  sum.append(el('p',T(`Noch offen: ${all.items} ${all.items===1?'Test':'Tests'}${all.unknown?`, davon ${all.unknown} ohne belegbare Dauer (nicht in der Summe)`:''}.`,`Still open: ${all.items} ${all.items===1?'test':'tests'}${all.unknown?`, ${all.unknown} of them without a known duration (not in the sum)`:''}.`),'strong'),
    facts([[T('Restzeit aller offenen Tests','Time left for all open tests'),pre(all.at_latest,T('höchstens','at most'),span(all.remaining_minutes))],
      [T('Alles fertig','All finished'),pre(all.at_latest,T('spätestens','at the latest'),when(all.end))]]),...timeline(q));
  for(const item of q.items){
    const li=el('li'),done=item.state.includes('erledigt'),late=item.at_latest;
    li.append(el('b',item.title),el('span',T(item.state,{'läuft':'running','geplant':'planned','angehalten':'stopped','erledigt':'done','vermutlich erledigt':'probably done'}[item.state]??item.state),'badge'+(item.state==='läuft'?'':' off')),el('p',item.text));
    const games=item.total_games?(item.games!=null?T(`${item.games} von ${late?'höchstens ':''}${item.total_games} Partien`,`${item.games} of ${late?'at most ':''}${item.total_games} games`):T(`${late?'höchstens ':''}${item.total_games} Partien`,`${late?'at most ':''}${item.total_games} games`)):null;
    if(games)li.append(el('p',games,'tiny'));
    li.append(facts(done?[[T('Tatsächliche Dauer','Actual duration'),span(item.total_minutes)],[T('Fertig seit','Finished'),when(item.end)]]:
      [[late?T('Gesamtdauer höchstens','Total duration at most'):T('Gesamtdauer','Total duration'),span(item.total_minutes)],
       [late?T('Restzeit höchstens','Time left at most'):T('Restzeit','Time left'),span(item.remaining_minutes)],
       [item.state==='geplant'?(item.earliest?T('Start frühestens','Start at the earliest'):T('Start voraussichtlich','Expected start')):T('Gestartet','Started'),when(item.start)],
       [late?T('Fertig spätestens','Finished at the latest'):T('Fertig voraussichtlich','Expected finish'),when(item.end)]]));
    if(item.note)li.append(el('p',item.note,'tiny'));
    if(item.basis)li.append(el('p',(item.estimate?T('Schätzung: ','Estimate: '):T('Grundlage: ','Based on: '))+item.basis+'.','tiny'));
    ol.append(li);
  }
  $('queuenote').textContent=T('Zeiten in deutscher Zeit, laufend neu berechnet. Wartende Tests sind direkt hintereinander gerechnet; Pausen dazwischen verschieben alles. Ein SPRT kann lange vor der Partiegrenze entscheiden. Vorbereitete und laufende Tests erscheinen von selbst','Times in German time, recalculated all the time. Waiting tests are counted back to back; pauses in between shift everything. An SPRT can decide long before the game limit. Prepared and running tests appear on their own')+(q.changed?T(', von Hand ergänzte Einträge Stand ',', entries added by hand as of ')+when(q.changed):'')+'.';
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
  sel.replaceChildren(new Option(T('– wählen –','– choose –'),''),...list().map(g=>new Option(`${g.n+1}: ${g.white} – ${g.black} ${g.result??''}${g.opening?' · '+g.opening:''}`,g.n)));
  if(keep===true){if(old!==''&&!list().some(g=>String(g.n)===old))sel.add(new Option(`${T('Partie','Game')} ${+old+1}`,old));sel.value=old}else if(list().length){sel.value=list()[0].n;load()}
}
async function load(){
  if($('pick').value==='')return;
  const r=await fetch(api('game',`run=${encodeURIComponent($('source').value)}&n=${$('pick').value}`));
  if(!r.ok)return;
  game=await r.json();at=game.plies.length-1;show();
}
function show(){
  if(!game){board($('rboard'),START);return}
  const t=game.tags,p=game.plies[at];
  board($('rboard'),p.fen,p.lm);$('rmaterial').textContent=material(p.fen);
  $('rpgn').replaceChildren(pgnLink($('source').value,$('pick').value,T('Diese Partie als PGN','This game as PGN')),' · ',pgnLink($('source').value,null,T('alle Partien','all games')));
  const clockOf=c=>{for(let i=at;i>0;i--)if(game.plies[i].clock!=null&&(i%2===1)===(c==='w'))return game.plies[i].clock;return null};
  player($('rbottom'),'white',t.White,null,clockOf('w'));player($('rtop'),'black',t.Black,null,clockOf('b'));
  $('rtitle').textContent=`${t.White} – ${t.Black}: ${t.Result}`;
  $('ropening').textContent=[t.ECO,t.Opening].filter(Boolean).join(' ')||(game.near?T('Startstellung ungefähr: ','Start position, approximately: ')+game.near:T('Kein Eröffnungsname in der Partie.','No opening name in the game.'));
  const info=[at?`${T('Zug','Move')} ${Math.ceil(at/2)}${at%2?'.':'…'} ${p.san}`:T('Anfangsstellung','Start position')];
  if(score(p))info.push(T('Bewertung ','Score ')+score(p)+T(' (Sicht Weiß)',' (from White)'));
  if(p.depth)info.push(T('Tiefe ','Depth ')+p.depth);
  if(p.time!=null)info.push(T('Zugzeit ','Move time ')+num(p.time,2)+' s');
  if(game.error)info.push(game.error);
  $('rinfo').textContent=info.join(' · ');
  curve($('rcurve'),game.plies.map((q,i)=>({...q,ply:i})).filter(q=>q.score!=null||q.mate!=null),game.plies.length-1,at);
  times($('rtimes'),game.plies,at);
  moveList($('rmoves'),game.plies,at,i=>{at=i;show()});
}
const go=i=>{if(game){at=Math.max(0,Math.min(game.plies.length-1,i));show()}};
$('first').onclick=()=>go(0);$('prev').onclick=()=>go(at-1);$('next').onclick=()=>go(at+1);$('last').onclick=()=>go(1e9);
$('loadarchive').onclick=loadArchive;
$('bigopen').onclick=()=>bigShow(true);$('bigclose').onclick=()=>bigShow(false);
$('bignext').onclick=()=>{bigAt++;bigSince=Date.now();$('bighold').setAttribute('aria-pressed','false');big()};
$('bighold').onclick=()=>{const b=$('bighold'),on=b.getAttribute('aria-pressed')!=='true';b.setAttribute('aria-pressed',on);b.textContent=on?T('Wieder wechseln','Rotate again'):T('Partie festhalten','Keep this game');bigSince=Date.now()};
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&!$('big').hidden)bigShow(false)});
$('source').onchange=()=>games();$('pick').onchange=load;
document.addEventListener('keydown',e=>{if(e.target.tagName==='SELECT')return;if(e.key==='ArrowLeft')go(at-1);if(e.key==='ArrowRight')go(at+1)});

async function refresh(){
  if(!document.hidden)try{
    const r=await fetch(api('state'),{cache:'no-store'});if(!r.ok)throw 0;
    state=await r.json();got=Date.now();$('offline').hidden=true;
    bot();runs();tunings();progress();events();balance();machine();queue();sources();big();
  }catch(e){$('offline').hidden=false}
  setTimeout(refresh,3000);
}
board($('rboard'),START);
refresh();setInterval(clocks,500);
document.addEventListener('visibilitychange',()=>{if(!document.hidden&&Date.now()-got>5000)fetch(api('state')).then(r=>r.json()).then(s=>{state=s;got=Date.now();bot()}).catch(()=>{})});
})();
