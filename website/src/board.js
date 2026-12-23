if(document.getElementById('board')){
const $=i=>document.getElementById(i);
// Moves: SiCE 0.3.60, go nodes 1000000, one thread, profile loaded with PersonalityFile
const fen='rnbqk2r/pppp1ppp/6n1/4p3/1b1P4/2N1P2P/PPP2PP1/R1BQKBNR';
const who=[['SiCE','f1d3',['Bd3. Ohne Profil entwickelt SiCE ruhig den Läufer.','Bd3. Without a profile SiCE calmly develops the bishop.']],
['Tal','d4e5',['dxe5. Schlägt sofort im Zentrum.','dxe5. Captures in the centre at once.']],
['Defender','a2a3',['a3. Fragt erst einmal den Läufer auf b4, was er will.','a3. First asks the bishop on b4 what it wants.']],
['Strangler','g1e2',['Nge2. Deckt den Springer auf c3 noch einmal.','Nge2. Gives the knight on c3 more support.']],
['Pawnsacker','h3h4',['h4. Schickt den Randbauern gegen den Springer auf g6.','h4. Sends the rook pawn at the knight on g6.']]];
const base='<path d="M24 88h52v-9H24z"/>',pc={
p:'<path d="M31 79c2-12 11-16 12-28h14c1 12 10 16 12 28z"/><circle cx="50" cy="38" r="14"/>'+base,
r:'<path d="M32 79l4-39h28l4 39zM28 18h11v8h6v-8h10v8h6v-8h11v22H28z"/>'+base,
n:'<path d="M30 79c0-20 17-25 17-38-8 6-15 13-22 11-6-2-5-9-1-14l15-19 3-9 8 8c20 3 27 24 25 61z"/><circle class="e" cx="42" cy="31" r="3"/>'+base,
b:'<path d="M31 79c1-9 9-12 10-19-9-9-9-24 9-40 18 16 18 31 9 40 1 7 9 10 10 19z"/><circle cx="50" cy="15" r="6"/><path class="l" d="M50 34v16M42 42h16"/>'+base,
q:'<path d="M30 79l-10-46 15 17 2-27 13 23 13-23 2 27 15-17-10 46z"/><circle cx="19" cy="29" r="5"/><circle cx="37" cy="18" r="5"/><circle cx="63" cy="18" r="5"/><circle cx="81" cy="29" r="5"/>'+base,
k:'<path d="M31 79C12 58 22 38 42 44l8 8 8-8c20-6 30 14 11 35z"/><path d="M46 10h8v8h8v8h-8v18h-8V26h-8v-8h8z"/>'+base};
let sq='';for(let i=0;i<64;i++){const x=i%8,y=i>>3;sq+=`<rect x="${x*100}" y="${y*100}" width="100" height="100" style="fill:var(--${(x+y)%2?'sqd':'sql'})"/>`}
let men='';fen.split('/').forEach((r,y)=>{let x=0;for(const c of r){if(c>0){x+=+c;continue}const w=c<'a';men+=`<g transform="translate(${x*100} ${y*100})" fill="${w?'#fff':'#20282d'}" stroke="${w?'#20282d':'#dfe5e8'}" stroke-width="2.5" stroke-linejoin="round" class="${w?'w':'k'}">${pc[c.toLowerCase()]}</g>`;x++}});
const at=s=>[(s.charCodeAt(0)-97)*100+50,(8-s[1])*100+50];
let cur=1;
function draw(){const [n,m,t]=who[cur],[a,b]=at(m),[c,d]=at(m.slice(2)),l=Math.hypot(c-a,d-b),u=(c-a)/l,v=(d-b)/l,q=(x,y)=>`<rect x="${x-50}" y="${y-50}" width="100" height="100" fill="#f4a825" opacity=".75"/>`,e=l-10,h=e-34,p=(k,s)=>`${a+u*k-v*s} ${b+v*k+u*s}`;
$('board').innerHTML=sq+q(a,b)+q(c,d)+`<g>${men}</g>`+`<path d="M${p(24,9)}L${p(h,9)}L${p(h,26)}L${p(e,0)}L${p(h,-26)}L${p(h,-9)}L${p(24,-9)}z" fill="#f4a825" stroke="#20282d" stroke-width="4" stroke-linejoin="round"/>`;
$('board').querySelectorAll('.e').forEach(x=>x.setAttribute('fill',x.parentNode.getAttribute('stroke')));
const en=document.documentElement.lang==='en';$('board').setAttribute('aria-label',en?`Chess board, ${n} plays ${t[1]}`:`Schachbrett, ${n} spielt ${t[0]}`);
$('say').innerHTML=`<b>${n}:</b> `+t[en?1:0];
[...$('who').children].forEach((x,i)=>x.setAttribute('aria-pressed',i===cur))}
$('who').innerHTML=who.map(w=>`<button type="button">${w[0]}</button>`).join('');
[...$('who').children].forEach((x,i)=>x.addEventListener('click',()=>{cur=i;draw()}));
window.drawBoard=draw;draw();}
