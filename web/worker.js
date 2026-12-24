// SiCE in a Web Worker (ME-385). Appended to sice.js by web/page.py.
// Messages in: {id, op: 'cmd' | 'why' | 'state', arg}. Messages out: {line} for each line that SiCE
// prints, then {id, value} when the call is done.
createSice({ print: line => postMessage({ line }), printErr: line => postMessage({ line: 'error: ' + line }) })
  .then(sice => {
    sice.ccall('sice_init');
    onmessage = ({ data: { id, op, arg } }) => {
      let value = null;
      if (op === 'cmd') sice.ccall('sice_command', null, ['string'], [arg]);
      else if (op === 'why') sice.ccall('sice_why', null, ['string'], [arg]);
      else value = JSON.parse(sice.ccall('sice_state', 'string'));
      postMessage({ id, value });
    };
    postMessage({ ready: true });
  })
  .catch(e => postMessage({ failed: String(e) }));
