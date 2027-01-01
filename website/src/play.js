// Page "Play against SiCE" (ME-386). The engine runs in a Web Worker, see web/. All chess rules
// (legal moves, notation, results) come from the engine.
{
const $ = id => document.getElementById(id);
const en = document.documentElement.lang === 'en', t = (de, english) => en ? english : de, lang = en ? 'en' : 'de';
const engineUrl = document.currentScript.dataset.engine;
const START = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
const NAMES = { p: t('Bauer', 'pawn'), n: t('Springer', 'knight'), b: t('Läufer', 'bishop'), r: t('Turm', 'rook'), q: t('Dame', 'queen'), k: t('König', 'king') };
const KEY = 'sice-play-1', SCORE = 'sice-play-score-1';
let moves = [], sans = [], me = 'w', state = null, sel = '', busy = true, drag = '';
let lines = [], calls = new Map(), nextId = 1, lastInfo = '', applied = '', hints = [];
// Giving up (ME-420): `foe` is who played SiCE's moves (false: more than one), `counted` that the
// game is in the record, `sure` that "Resign" was pressed once.
let resigned = false, counted = false, foe = null, sure = false;
// Analysis (ME-412): the position looked at, null while playing. The game itself stays as it is.
let an = null, running = null;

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
    if (!an && /^info depth .* score /.test(data.line)) { lastInfo = data.line; showInfo(); }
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
  save();
}
function save() {
  try { localStorage.setItem(KEY, JSON.stringify({ moves, sans, me, colour: $('colour').value, opponent: $('opponent').value, level: $('level').value, time: $('time').value, resigned, counted, foe })); } catch {}
}

// --- record ------------------------------------------------------------------------------------
// Wins, draws and losses per opponent. Read again before every change, for a second tab.
let score = {};
function readScore() { try { score = JSON.parse(localStorage.getItem(SCORE)) || {}; } catch {} }
// Every game counts once, with its first result, also if moves are taken back afterwards.
function count() {
  if (counted || !over()) return;
  counted = true;
  if (foe !== false) {
    readScore();
    const who = foe ?? $('opponent').value, won = state.result === '1-0' ? 'w' : state.result === '0-1' ? 'b' : '';
    (score[who] ||= [0, 0, 0])[resigned ? 2 : !won ? 1 : won === me ? 0 : 2]++;
    try { localStorage.setItem(SCORE, JSON.stringify(score)); } catch {}
    drawScore();
  }
  save();
}
function drawScore() {
  const games = ([, r]) => r[0] + r[1] + r[2], rows = Object.entries(score).sort((a, b) => games(b) - games(a) || a[0].localeCompare(b[0]));
  $('score').hidden = !rows.length; $('noscore').hidden = !!rows.length;
  $('score').tBodies[0].replaceChildren(...rows.map(([who, r]) => {
    const tr = document.createElement('tr');
    tr.append(Object.assign(document.createElement('th'), { scope: 'row', textContent: who || 'SiCE' }),
      ...r.map(n => Object.assign(document.createElement('td'), { textContent: n })));
    return tr;
  }));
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
const over = () => resigned || (!!state && state.result !== '*');
const mine = () => state && !over() && state.white === (me === 'w');
async function turn() {
  await sync();
  while (!over() && !mine()) {
    busy = true; status(); draw();
    const who = $('opponent').value;
    await applyLevel();
    const out = await ask('cmd', 'go movetime ' + $('time').value);
    const best = (out.find(l => l.startsWith('bestmove')) || '').split(' ')[1];
    if (!state.moves[best]) return fail(String(best));
    sans.push(state.moves[best]); moves.push(best);
    foe = foe === null || foe === who ? who : false;
    await sync();
  }
  count();
  busy = false; status(); draw();
}
async function play(uci) {
  if (busy || over() || !state.moves[uci]) return;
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
    if (s) { moves = s.moves; sans = s.sans; me = s.me; resigned = !!s.resigned; counted = !!s.counted; foe = s.foe ?? null; $('colour').value = s.colour || me; $('opponent').value = s.opponent; $('level').value = s.level; $('time').value = s.time; }
  } catch {}
  readScore(); drawScore();
  await turn();
}
async function newGame() {
  if (an) await endAnalysis();
  busy = true; moves = []; sans = []; hints = []; sel = ''; resigned = counted = sure = false; foe = null; me = $('colour').value; lastInfo = '';
  $('info').textContent = ''; $('words').textContent = ''; $('promo').hidden = true;
  draw();
  await call('cmd', 'ucinewgame');
  await turn();
}
async function undo() {
  // Back to the player's own last decision.
  const n = (moves.length % 2 === 0) === (me === 'w') ? 2 : 1;
  moves.splice(-n); sans.splice(-n); if (!moves.length) foe = null; sel = ''; $('words').textContent = ''; $('promo').hidden = true;
  busy = true; draw(); await turn();
}
async function say(op, arg, after) {
  busy = true; status(t('SiCE überlegt …', 'SiCE is thinking …')); draw();
  // Judged by the plain SiCE at full strength, not by the opponent's style.
  await call('cmd', 'setoption name PersonalityFile value ');
  applied = '';
  const out = await ask(op, arg);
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

// Two presses, so that a game is not lost by accident.
function resign(e) {
  if (e.detail > 1) return;
  if (!sure) { sure = true; return draw(); }
  sure = false; resigned = true; sel = ''; $('promo').hidden = true; $('words').textContent = '';
  count(); status(); draw();
}

// --- analysis ---------------------------------------------------------------------------------
// The position to analyse: after `ply` moves of the game, or a position of its own (fen).
function look(ply, fen) {
  an.ply = Math.max(0, Math.min(ply, moves.length));
  an.cmd = fen ? 'position fen ' + fen : 'position startpos' + (an.ply ? ' moves ' + moves.slice(0, an.ply).join(' ') : '');
  an.fen = fen || ''; an.done = false;
  $('fenerror').textContent = '';
  draw();
  if (!running) running = analyse().finally(() => running = null);
}
// One thread: a search cannot be stopped from outside. So it runs in steps of at most a second,
// and a new position is taken up after the step that is running. The hash table keeps what was found.
async function analyse() {
  while (an && !an.done) {
    const cmd = an.cmd, current = () => an && an.cmd === cmd;
    if ((await ask('cmd', cmd)).some(l => l.startsWith('info string error'))) {
      if (!current()) continue;
      if (!an.shown) { look(moves.length); continue; }
      $('fenerror').textContent = t('Das ist keine gültige Stellung.', 'That is not a valid position.');
      // Back to the position shown before.
      an.cmd = an.shown.cmd; an.fen = an.shown.fen; an.ply = an.shown.ply; an.done = false;
      continue;
    }
    const at = await call('state');
    if (!current()) continue;
    an.state = at; an.shown = { cmd, fen: an.fen, ply: an.ply }; an.found = []; an.depth = 0;
    draw();
    if (at.result === '*') for (const ms of [300, 700, 1000, 1000, 1000]) {
      const out = await ask('cmd', 'go movetime ' + ms);
      if (!current()) break;
      // The last line of each variation; bounds of the first one are no results.
      const best = [];
      for (const l of out) {
        const m = l.match(/^info depth (\d+) .* multipv (\d+) score (cp|mate) (-?\d+) (?!lowerbound|upperbound).* pv (.+)$/);
        if (m) best[m[2] - 1] = { depth: +m[1], mate: m[3] === 'mate', value: m[4] * (at.white ? 1 : -1), pv: m[5] };
      }
      for (const v of best) v.san = await call('line', v.pv.split(' ').slice(0, 10).join(' '));
      if (!current()) break;
      an.found = best; an.depth = best[0]?.depth || 0;
      draw();
    }
    if (current()) { an.done = true; draw(); }
  }
}
// Scores from White's point of view.
const scoreText = v => v.mate ? (v.value > 0 ? '+' : '-') + t('Matt ', 'mate ') + Math.abs(v.value)
  : (v.value / 100).toLocaleString(lang, { minimumFractionDigits: 2, signDisplay: 'exceptZero' });
function drawAnalysis() {
  const shown = an.shown, result = an.state?.result || '*', top = an.found?.[0];
  $('status').textContent = result !== '*'
    ? result === '1/2-1/2' ? (Object.keys(an.state.moves).length ? t('Remis.', 'Draw.') : t('Patt. Remis.', 'Stalemate. Draw.'))
      : result === '1-0' ? t('Matt. Weiß hat gewonnen.', 'Checkmate. White wins.') : t('Matt. Schwarz hat gewonnen.', 'Checkmate. Black wins.')
    : !top ? t('SiCE rechnet …', 'SiCE is calculating …')
    : t('Bewertung ', 'Evaluation ') + scoreText(top) + (top.mate ? '' : ' ' + (Math.abs(top.value) < 50 ? t('(ausgeglichen)', '(equal)') : top.value > 0 ? t('(Weiß steht besser)', '(White is better)') : t('(Schwarz steht besser)', '(Black is better)')));
  const where = !shown ? '' : shown.fen ? t('Eigene Stellung', 'Your position') : shown.ply ? t(`Nach Zug ${shown.ply} von ${moves.length}`, `After move ${shown.ply} of ${moves.length}`) : t('Anfangsstellung', 'Start position');
  $('info').textContent = where + (shown && result === '*' ? ` · ${an.state.white ? t('Weiß', 'White') : t('Schwarz', 'Black')} ${t('am Zug', 'to move')}` : '') + (an.depth ? ` · ${t('Tiefe', 'depth')} ${an.depth}${an.done ? '' : ' …'}` : '');
  $('lines').replaceChildren(...(an.found || []).map(v => {
    const li = document.createElement('li');
    li.append(Object.assign(document.createElement('b'), { textContent: scoreText(v) }), Object.assign(document.createElement('span'), { textContent: v.san }));
    return li;
  }));
  // Buttons go by the position asked for, so that several presses in a row work.
  $('first').disabled = $('prev').disabled = !an.fen && an.ply <= 0;
  $('next').disabled = $('last').disabled = !an.fen && an.ply >= moves.length;
}
let gameInfo = '';
async function toggleAnalysis() {
  if (!an) {
    if (busy) return;
    busy = true; sel = ''; $('promo').hidden = true; $('words').textContent = ''; gameInfo = $('info').textContent; draw();
    // The plain SiCE at full strength, not the opponent's style.
    for (const c of ['PersonalityFile value ', 'UCI_LimitStrength value false', 'UCI_AnalyseMode value true', 'MultiPV value 3']) await call('cmd', 'setoption name ' + c);
    applied = ''; busy = false; an = {};
    return look(moves.length);
  }
  await endAnalysis();
  await turn();
}
async function endAnalysis() {
  an = null; busy = true; $('lines').replaceChildren(); $('fen').value = ''; status(); draw();
  await running;
  for (const c of ['MultiPV value 1', 'UCI_AnalyseMode value false']) await call('cmd', 'setoption name ' + c);
  $('info').textContent = gameInfo;
}

// --- board ------------------------------------------------------------------------------------
function status(text) {
  if (an) return;
  const r = state?.result, won = r === '1-0' ? 'w' : r === '0-1' ? 'b' : '';
  $('status').textContent = text || (resigned ? t('Du hast aufgegeben. SiCE hat gewonnen.', 'You resigned. SiCE wins.')
    : r === '1/2-1/2' ? (Object.keys(state.moves).length ? '' : t('Patt. ', 'Stalemate. ')) + t('Remis.', 'Draw.')
    : won ? (won === me ? t('Matt. Du hast gewonnen.', 'Checkmate. You win.') : t('Matt. SiCE hat gewonnen.', 'Checkmate. SiCE wins.'))
    : busy ? t('SiCE denkt nach …', 'SiCE is thinking …')
    : (state.check ? t('Schach. ', 'Check. ') : '') + t('Du bist am Zug.', 'Your move.'));
}
const cells = [...Array(64)].map(() => { const b = document.createElement('button'); b.type = 'button'; $('squares').append(b); return b; });
function draw() {
  const view = an?.state || state;
  const men = {}, [rows, side] = (view?.fen || START).split(' ');
  rows.split('/').forEach((row, y) => { let x = 0; for (const c of row) { if (c > 0) x += +c; else men['abcdefgh'[x++] + (8 - y)] = c; } });
  const last = (an ? (an.shown && !an.shown.fen ? moves[an.shown.ply - 1] : '') : moves.at(-1)) || '', targets = sel ? Object.keys(state.moves).filter(m => m.startsWith(sel)).map(m => m.slice(2, 4)) : [];
  cells.forEach((b, i) => {
    const x = me === 'w' ? i % 8 : 7 - i % 8, y = me === 'w' ? 8 - (i >> 3) : 1 + (i >> 3), sq = 'abcdefgh'[x] + y, c = men[sq];
    b.dataset.sq = sq;
    const white = c && c < 'a', king = c && c === (side === 'w' ? 'K' : 'k');
    b.className = [(x + y) % 2 ? 'd' : '', last.slice(0, 2) === sq || last.slice(2, 4) === sq ? 'last' : '', sel === sq ? 'sel' : '',
      targets.includes(sq) ? 'to' : '', c ? 'cap' : '', king && view?.check ? 'check' : ''].join(' ');
    b.innerHTML = (c ? `<svg class="${white ? 'w' : 'b'}"><use href="#${c.toLowerCase()}"/></svg>` : '') +
      (i % 8 === 0 ? `<i class="r">${y}</i>` : '') + (i > 55 ? `<i class="f">${sq[0]}</i>` : '');
    b.setAttribute('aria-label', sq + (c ? ', ' + (white ? t('weiß: ', 'white ') : t('schwarz: ', 'black ')) + NAMES[c.toLowerCase()] : ''));
  });
  $('moves').textContent = sans.map((s, i) => (i % 2 ? '' : i / 2 + 1 + '. ') + s).join(' ') || t('Noch kein Zug.', 'No moves yet.');
  $('moves').scrollTop = 1e6;
  $('new').disabled = busy; $('explain').disabled = busy || !!an;
  $('hint').disabled = busy || !!an || !mine();
  $('analysis').hidden = !an;
  $('analyse').disabled = busy;
  $('analyse').textContent = an ? t('Zurück zur Partie', 'Back to the game') : t('Analyse', 'Analyse');
  $('hint').textContent = [t('Tipp', 'Hint'), t('Tipp: Welche Figur?', 'Hint: Which piece?'), t('Tipp: Welcher Zug?', 'Hint: Which move?')][hints.length] || t('Tipp', 'Hint');
  $('check').disabled = busy || !!an || ownPly() < 0;
  $('undo').disabled = $('check').disabled || resigned;
  // Not before the first own move: such a game has not really begun.
  $('resign').disabled = busy || !!an || !mine() || ownPly() < 0;
  if ($('resign').disabled) sure = false;
  $('resign').textContent = sure ? t('Wirklich aufgeben?', 'Really resign?') : t('Aufgeben', 'Resign');
  if (an) drawAnalysis();
}
function choose(sq) {
  if (busy || an || !mine()) return;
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
  if (e.pointerType !== 'mouse' || busy || an || !mine() || !sq || sel === sq) return;
  if (Object.keys(state.moves).some(m => m.startsWith(sq))) { sel = sq; drag = sq; $('promo').hidden = true; draw(); }
});
addEventListener('pointerup', e => {
  if (!drag) return;
  const sq = document.elementFromPoint(e.clientX, e.clientY)?.closest('#squares button')?.dataset.sq;
  if (sq && sq !== drag) choose(sq);
  setTimeout(() => drag = '');
});
$('new').onclick = newGame; $('resign').onclick = resign; $('undo').onclick = undo; $('check').onclick = why; $('hint').onclick = hint;
$('explain').onclick = () => say('cmd', 'explain');
$('analyse').onclick = toggleAnalysis;
// From a position of its own the buttons lead back into the game.
$('first').onclick = () => look(0); $('last').onclick = () => look(moves.length);
$('prev').onclick = () => look(an.fen ? moves.length : an.ply - 1); $('next').onclick = () => look(an.fen ? moves.length : an.ply + 1);
$('load').onsubmit = e => { e.preventDefault(); const fen = $('fen').value.trim(); if (an && fen) look(an.ply, fen); };
// Anything else pressed takes the question back.
addEventListener('click', e => { if (sure && e.target.closest('#resign') === null) { sure = false; draw(); } }, true);
addEventListener('keydown', e => {
  const b = an && !e.target.closest('input, select') && { ArrowLeft: 'prev', ArrowRight: 'next' }[e.key];
  if (b && !$(b).disabled) { e.preventDefault(); $(b).click(); }
});
$('setup').onsubmit = e => e.preventDefault();
// Kept at once, not only with the next move; before the saved game is loaded there is nothing to keep.
$('setup').onchange = () => { if (state) save(); };
draw();
}
