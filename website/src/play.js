// Page "Play against SiCE" (ME-386). The engine runs in a Web Worker, see web/. All chess rules
// (legal moves, notation, results) come from the engine.
{
const $ = id => document.getElementById(id);
const en = document.documentElement.lang === 'en', t = (de, english) => en ? english : de, lang = en ? 'en' : 'de';
const engineUrl = document.currentScript.dataset.engine;
const START = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
const NAMES = { p: t('Bauer', 'pawn'), n: t('Springer', 'knight'), b: t('Läufer', 'bishop'), r: t('Turm', 'rook'), q: t('Dame', 'queen'), k: t('König', 'king') };
const KEY = 'sice-play-1';
let moves = [], sans = [], me = 'w', state = null, sel = '', busy = true, drag = '';
let lines = [], calls = new Map(), nextId = 1, lastInfo = '', applied = '', hints = [];

// --- engine -----------------------------------------------------------------------------------
const worker = new Worker(engineUrl);
const call = (op, arg) => new Promise(done => { calls.set(nextId, done); worker.postMessage({ id: nextId++, op, arg }); });
const fail = text => { busy = true; $('status').textContent = t('SiCE läuft hier leider nicht.', 'Sorry, SiCE does not run here.');
  $('info').textContent = t('Lade die Seite neu oder nimm einen aktuellen Browser. ', 'Reload the page or use a current browser. ') + text; draw(); };
worker.onerror = e => fail(e.message || '');
worker.onmessage = ({ data }) => {
  if (data.failed) return fail(data.failed);
  if (data.ready) return start();
  if (data.line !== undefined) {
    lines.push(data.line);
    if (/^info depth .* score /.test(data.line)) { lastInfo = data.line; showInfo(); }
    return;
  }
  calls.get(data.id)?.(data.value);
  calls.delete(data.id);
};
const ask = async (op, arg) => { lines = []; await call(op, arg); return lines; };

function showInfo() {
  const n = k => +(lastInfo.match(new RegExp(` ${k} (-?\\d+)`)) || [])[1];
  const mate = n('mate'), cp = n('cp');
  const score = Number.isNaN(mate) ? (cp / 100).toLocaleString(lang, { minimumFractionDigits: 2, signDisplay: 'exceptZero' }) : (mate < 0 ? t('Matt gegen sich in ', 'mated in ') : t('Matt in ', 'mate in ')) + Math.abs(mate);
  const nodes = n('nodes').toLocaleString(lang);
  $('info').textContent = t(`SiCE sieht sich bei ${score}, Tiefe ${n('depth')}, ${nodes} Stellungen`, `SiCE rates its position ${score}, depth ${n('depth')}, ${nodes} positions`);
}

// --- game -------------------------------------------------------------------------------------
async function sync() {
  await call('cmd', 'position startpos' + (moves.length ? ' moves ' + moves.join(' ') : ''));
  state = await call('state');
  if (moves.join() !== hints.at) hints = Object.assign([], { at: moves.join() });
  try { localStorage.setItem(KEY, JSON.stringify({ moves, sans, me, opponent: $('opponent').value, level: $('level').value, time: $('time').value })); } catch {}
}
async function applyLevel() {
  const want = $('opponent').value + '|' + $('level').value;
  if (want === applied) return;
  // The profile first: it may set the strength itself.
  await call('cmd', $('opponent').value ? 'setoption name Personality value ' + $('opponent').value : 'setoption name PersonalityFile value ');
  const elo = $('level').value;
  if (elo) await call('cmd', 'setoption name UCI_Elo value ' + elo);
  await call('cmd', 'setoption name UCI_LimitStrength value ' + !!elo);
  applied = want;
}
const mine = () => state && state.result === '*' && state.white === (me === 'w');
async function turn() {
  await sync();
  while (state.result === '*' && !mine()) {
    busy = true; status(); draw();
    await applyLevel();
    const out = await ask('cmd', 'go movetime ' + $('time').value);
    const best = (out.find(l => l.startsWith('bestmove')) || '').split(' ')[1];
    if (!state.moves[best]) return fail(String(best));
    sans.push(state.moves[best]); moves.push(best);
    await sync();
  }
  busy = false; status(); draw();
}
async function play(uci) {
  if (busy || !state.moves[uci]) return;
  busy = true; sel = ''; $('promo').hidden = true; $('words').textContent = ''; draw();
  sans.push(state.moves[uci]); moves.push(uci);
  await turn();
}
async function start() {
  const uci = await ask('cmd', 'uci');
  const names = (uci.find(l => l.startsWith('option name Personality type')) || '').split(' var ').slice(1).filter(n => n !== '<none>');
  $('opponent').innerHTML = '<option value="">SiCE</option>';
  for (const n of names) $('opponent').add(new Option(n, n));
  await call('cmd', 'setoption name Hash value 32');
  await call('cmd', 'setoption name SimulateThinkingTime value false');
  await call('cmd', 'setoption name Language value ' + t('German', 'English'));
  try {
    const s = JSON.parse(localStorage.getItem(KEY));
    if (s) { moves = s.moves; sans = s.sans; me = s.me; $('colour').value = me; $('opponent').value = s.opponent; $('level').value = s.level; $('time').value = s.time; }
  } catch {}
  await turn();
}
async function newGame() {
  busy = true; moves = []; sans = []; hints = []; sel = ''; me = $('colour').value; lastInfo = '';
  $('info').textContent = ''; $('words').textContent = ''; $('promo').hidden = true;
  draw();
  await call('cmd', 'ucinewgame');
  await turn();
}
async function undo() {
  // Back to the player's own last decision.
  const n = (moves.length % 2 === 0) === (me === 'w') ? 2 : 1;
  moves.splice(-n); sans.splice(-n); sel = ''; $('words').textContent = ''; $('promo').hidden = true;
  busy = true; draw(); await turn();
}
async function say(op, arg, after) {
  busy = true; status(t('SiCE überlegt …', 'SiCE is thinking …')); draw();
  // Judged by the plain SiCE at full strength, not by the opponent's style.
  await call('cmd', 'setoption name PersonalityFile value ');
  applied = '';
  const out = await ask(op, arg);
  // "Check my move" runs two separate searches. If the second one rates the own move at least as
  // high as SiCE's choice, the comparison says nothing.
  const cmp = op === 'why' && /^(?:Best|Bester Zug): \S+ ([+-][\d.]+), (\S+): ([+-][\d.]+)/.exec(out[0]);
  const fine = cmp && +cmp[3] >= +cmp[1];
  if (fine) out.splice(0, out.length, t(`SiCE findet nichts Besseres als ${cmp[2]}.`, `SiCE finds nothing better than ${cmp[2]}.`));
  if (op === 'hint') { hints.push(...out); out.splice(0, out.length, ...hints); }
  show(out);
  if (after) await after();
  busy = false; status(); draw();
}
const show = out => $('words').replaceChildren(...out.map(l => Object.assign(document.createElement('p'), { textContent: l })));
// Theme, piece, move: each press tells a little more about the same position.
const hint = () => hints.length < 3 ? say('hint', String(hints.length + 1)) : show(hints);
const ownPly = () => { const i = moves.length - 1; return i < 0 ? -1 : (i % 2 === 0) === (me === 'w') ? i : i - 1; };
async function why() {
  busy = true; draw();
  const i = ownPly();
  await call('cmd', 'position startpos' + (i ? ' moves ' + moves.slice(0, i).join(' ') : ''));
  await say('why', moves[i], sync);
}

// --- board ------------------------------------------------------------------------------------
function status(text) {
  const r = state?.result, won = r === '1-0' ? 'w' : r === '0-1' ? 'b' : '';
  $('status').textContent = text || (r === '1/2-1/2' ? t('Remis.', 'Draw.')
    : won ? (won === me ? t('Matt. Du hast gewonnen.', 'Checkmate. You win.') : t('Matt. SiCE hat gewonnen.', 'Checkmate. SiCE wins.'))
    : busy ? t('SiCE denkt nach …', 'SiCE is thinking …')
    : (state.check ? t('Schach. ', 'Check. ') : '') + t('Du bist am Zug.', 'Your move.'));
}
const cells = [...Array(64)].map(() => { const b = document.createElement('button'); b.type = 'button'; $('squares').append(b); return b; });
function draw() {
  const men = {}, [rows, side] = (state?.fen || START).split(' ');
  rows.split('/').forEach((row, y) => { let x = 0; for (const c of row) { if (c > 0) x += +c; else men['abcdefgh'[x++] + (8 - y)] = c; } });
  const last = moves.at(-1) || '', targets = sel ? Object.keys(state.moves).filter(m => m.startsWith(sel)).map(m => m.slice(2, 4)) : [];
  cells.forEach((b, i) => {
    const x = me === 'w' ? i % 8 : 7 - i % 8, y = me === 'w' ? 8 - (i >> 3) : 1 + (i >> 3), sq = 'abcdefgh'[x] + y, c = men[sq];
    b.dataset.sq = sq;
    const white = c && c < 'a', king = c && c === (side === 'w' ? 'K' : 'k');
    b.className = [(x + y) % 2 ? 'd' : '', last.slice(0, 2) === sq || last.slice(2, 4) === sq ? 'last' : '', sel === sq ? 'sel' : '',
      targets.includes(sq) ? 'to' : '', c ? 'cap' : '', king && state?.check ? 'check' : ''].join(' ');
    b.innerHTML = (c ? `<svg class="${white ? 'w' : 'b'}"><use href="#${c.toLowerCase()}"/></svg>` : '') +
      (i % 8 === 0 ? `<i class="r">${y}</i>` : '') + (i > 55 ? `<i class="f">${sq[0]}</i>` : '');
    b.setAttribute('aria-label', sq + (c ? ', ' + (white ? t('weiß: ', 'white ') : t('schwarz: ', 'black ')) + NAMES[c.toLowerCase()] : ''));
  });
  $('moves').textContent = sans.map((s, i) => (i % 2 ? '' : i / 2 + 1 + '. ') + s).join(' ') || t('Noch kein Zug.', 'No moves yet.');
  $('moves').scrollTop = 1e6;
  $('new').disabled = busy; $('explain').disabled = busy;
  $('hint').disabled = busy || !mine();
  $('hint').textContent = [t('Tipp', 'Hint'), t('Tipp: Welche Figur?', 'Hint: Which piece?'), t('Tipp: Welcher Zug?', 'Hint: Which move?')][hints.length] || t('Tipp', 'Hint');
  $('undo').disabled = $('check').disabled = busy || ownPly() < 0;
}
function choose(sq) {
  if (busy || !mine()) return;
  const found = Object.keys(state.moves).filter(m => sel && m.startsWith(sel + sq));
  $('promo').hidden = true;
  if (found.length === 1) return play(found[0]);
  if (found.length > 1) {
    $('promo').replaceChildren(...['q', 'r', 'b', 'n'].map(p => {
      const b = Object.assign(document.createElement('button'), { type: 'button', textContent: NAMES[p] });
      b.onclick = () => play(sel + sq + p); return b;
    }));
    $('promo').hidden = false; $('promo').firstChild.focus(); return;
  }
  sel = sel !== sq && Object.keys(state.moves).some(m => m.startsWith(sq)) ? sq : '';
  draw();
}
// Click or tap a piece and its target; with a mouse, dragging works as well.
$('squares').addEventListener('click', e => { const b = e.target.closest('button'); if (b && !drag) choose(b.dataset.sq); drag = ''; });
$('squares').addEventListener('pointerdown', e => {
  drag = '';
  const sq = e.target.closest('button')?.dataset.sq;
  if (e.pointerType !== 'mouse' || busy || !mine() || !sq || sel === sq) return;
  if (Object.keys(state.moves).some(m => m.startsWith(sq))) { sel = sq; drag = sq; $('promo').hidden = true; draw(); }
});
addEventListener('pointerup', e => {
  if (!drag) return;
  const sq = document.elementFromPoint(e.clientX, e.clientY)?.closest('#squares button')?.dataset.sq;
  if (sq && sq !== drag) choose(sq);
  setTimeout(() => drag = '');
});
$('new').onclick = newGame; $('undo').onclick = undo; $('check').onclick = why; $('hint').onclick = hint;
$('explain').onclick = () => say('cmd', 'explain');
$('setup').onsubmit = e => e.preventDefault();
draw();
}
