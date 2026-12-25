// SiCE in a Web Worker (ME-386), next to sice.js and sice.wasm. The ?v=... of its own address is
// passed on, so that a browser never mixes files of two versions.
// Messages in: {id, op: 'cmd' | 'why' | 'hint' | 'state' | 'line', arg}. Messages out: {line} for each line that SiCE
// prints, {id, value} when the call is done, {ready} after loading or {failed}.
const post = message => self.postMessage(message);
importScripts('sice.js' + self.location.search);
createSice({
  locateFile: file => file + self.location.search,
  print: line => post({ line }),
  printErr: line => post({ line: 'error: ' + line }),
}).then(sice => {
  sice.ccall('sice_init');
  self.onmessage = ({ data: { id, op, arg } }) => {
    let value = null;
    try {
      if (op === 'cmd') sice.ccall('sice_command', null, ['string'], [arg]);
      else if (op === 'why') sice.ccall('sice_why', null, ['string'], [arg]);
      else if (op === 'hint') sice.ccall('sice_hint', null, ['string'], [arg]);
      else if (op === 'line') value = sice.ccall('sice_line', 'string', ['string'], [arg]);
      else value = JSON.parse(sice.ccall('sice_state', 'string'));
    } catch (e) { return post({ failed: String(e) }); }
    post({ id, value });
  };
  post({ ready: true });
}).catch(e => post({ failed: String(e) }));
