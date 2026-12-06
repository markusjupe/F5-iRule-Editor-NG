/* ===================== CORE: tokenizer + static checker (no DOM) ===================== */

const KNOWN_EVENTS = new Set([
  'RULE_INIT', 'RULE_EXIT', 'FLOW_INIT', 'FLOW_EXIT',
  'CLIENT_ACCEPTED', 'CLIENT_CLOSED', 'CLIENT_DATA',
  'SERVER_CONNECTED', 'SERVER_CLOSED', 'SERVER_DATA',
  'CLIENTSSL_CLIENTCERT', 'CLIENTSSL_DATA', 'CLIENTSSL_HANDSHAKE', 'CLIENTSSL_SERVERHELLO_SEND',
  'SERVERSSL_DATA', 'SERVERSSL_HANDSHAKE', 'SERVERSSL_SERVERCERT',
  'HTTP_REQUEST', 'HTTP_REQUEST_DATA', 'HTTP_REQUEST_RELEASE', 'HTTP_REQUEST_SEND',
  'HTTP_RESPONSE', 'HTTP_RESPONSE_DATA', 'HTTP_RESPONSE_RELEASE', 'HTTP_RESPONSE_CONTINUE',
  'HTTP_PROXY_REQUEST', 'HTTP_PROXY_RESPONSE', 'HTTP_CLASS_SELECTED', 'HTTP_CLASS_FAILED',
  'LB_SELECTED', 'LB_FAILED', 'LB_QUEUED',
  'STREAM_MATCHED', 'PERSIST_DOWN',
  'ACCESS_ACL_ALLOWED', 'ACCESS_ACL_DENIED', 'ACCESS_POLICY_COMPLETED',
  'ACCESS_SESSION_STARTED', 'ACCESS_SESSION_CLOSED',
  'DNS_REQUEST', 'DNS_RESPONSE', 'SIP_REQUEST', 'SIP_RESPONSE'
]);

// Subcommands checked for the namespaces listed here (unknown ones are only "info", never errors)
const SUBCOMMANDS = {
  HTTP: ('header uri query path host method status version cookie payload redirect respond retry close ' +
         'disable enable collect release passthru password username sanitize tag proxy explicit auth cache ' +
         'compress has is_redirect').split(' '),
  TCP: 'close collect release local remote payload respond write options notify timeout mss client_port local_port remote_port server_port'.split(' '),
  IP: 'client_addr remote_addr local_addr server_addr protocol ttl tos idle_timeout addr'.split(' '),
  LB: 'server reselect failed down status mode detach'.split(' '),
  STREAM: 'expression enable disable replace matchend'.split(' '),
  SSL: 'cert key cipher version sni extensions verify handshake profile renegotiate'.split(' ')
};
SUBCOMMANDS.CLIENTSSL = SUBCOMMANDS.SSL;
SUBCOMMANDS.SERVERSSL = SUBCOMMANDS.SSL;

// Tcl built-ins and common iRule commands (used to flag likely typos at the start of a line)
const KNOWN_CMDS = new Set((
  'after append apply array binary break catch cd chan clock close concat continue dict else elseif ' +
  'encoding eof error eval exec exit expr fconfigure file flush for foreach format gets glob global if ' +
  'incr info interp join lappend lassign lindex linsert list llength lmap lrange lreplace lreverse lsearch ' +
  'lsort namespace open package parray pid proc puts pwd read regexp regsub rename return scan seek set ' +
  'split string subst switch then throw time trace try unset update uplevel upvar variable vwait while ' +
  'source default yield coroutine ' +
  'accept active b64decode b64encode bytes call class clientside cookie crc32 decode_uri discard drop ' +
  'encode_uri findclass findstr forward getfield htons log matchclass md5 node nodes ntohs persist pool ' +
  'priority rate-class listen reject serverside session sha1 sha256 snat snatpool standby substr table virtual'
).split(/\s+/));

// Keywords for syntax colouring
const TOK_KW = new Set((
  'when if elseif else then switch default foreach for while return break continue proc set expr catch ' +
  'error incr after array append lappend unset global variable upvar eval priority throw try list string ' +
  'log table class persist pool virtual drop discard accept reject call snat node active standby'
).split(/\s+/));

function esc(s) {
  return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

/* ---------- Tokenizer for syntax colouring. Concatenated tokens always equal the input. ---------- */
function tokenize(src) {
  const out = [];
  const n = src.length;
  const RE_WORD = /[^\s{}\[\]";$]+/y;
  const RE_VAR = /\$(?:\{[^}\n]*\}|(?:::)?[A-Za-z_]\w*(?:::\w+)*)/y;
  let i = 0, depth = 0, cmdStart = true, prev = '';
  while (i < n) {
    const c = src[i];
    if (c === ' ' || c === '\t' || c === '\r' || c === '\n') {
      let j = i;
      while (j < n && /[ \t\r\n]/.test(src[j])) j++;
      const seg = src.slice(i, j);
      if (seg.indexOf('\n') >= 0) { cmdStart = true; prev = ''; }
      out.push(['ws', seg]); i = j; continue;
    }
    if (c === '#' && cmdStart) {
      let j = src.indexOf('\n', i); if (j < 0) j = n;
      out.push(['c', src.slice(i, j)]); i = j; continue;
    }
    if (c === '"') {
      let j = i + 1;
      while (j < n && src[j] !== '"') { if (src[j] === '\\') j++; j++; }
      j = Math.min(n, j + 1);
      out.push(['s', src.slice(i, j)]); i = j; cmdStart = false; prev = ''; continue;
    }
    if (c === '{' || c === '[') {
      depth++; out.push(['b' + (depth % 3), c]); i++; cmdStart = true; prev = ''; continue;
    }
    if (c === '}' || c === ']') {
      out.push(['b' + (depth % 3), c]); depth = Math.max(0, depth - 1); i++; cmdStart = false; prev = ''; continue;
    }
    if (c === ';') { out.push(['p', c]); i++; cmdStart = true; prev = ''; continue; }
    if (c === '$') {
      RE_VAR.lastIndex = i;
      const m = RE_VAR.exec(src);
      if (m) { out.push(['v', m[0]]); i += m[0].length; }
      else { out.push(['w', c]); i++; }
      cmdStart = false; prev = ''; continue;
    }
    RE_WORD.lastIndex = i;
    const m = RE_WORD.exec(src);
    const w = m ? m[0] : c;
    i += w.length;
    let type = 'w';
    if (prev === 'when' && /^[A-Z][A-Z0-9_]*$/.test(w)) type = 'e';
    else if (prev === 'priority' && /^\d+$/.test(w)) type = 'num';
    else if (/^-?\d+(\.\d+)?$/.test(w)) type = 'num';
    else if (w.indexOf('::') >= 0) type = 'n';
    else if (TOK_KW.has(w)) type = 'k';
    out.push([type, w]);
    prev = w; cmdStart = false;
  }
  return out;
}

/* ---------- Static checker ---------- */
function analyze(src) {
  const diags = [], blocks = [], procs = new Set();

  const starts = [0];
  for (let k = 0; k < src.length; k++) if (src.charCodeAt(k) === 10) starts.push(k + 1);
  const lineOf = pos => {
    let lo = 0, hi = starts.length - 1;
    while (lo < hi) { const mid = (lo + hi + 1) >> 1; if (starts[mid] <= pos) lo = mid; else hi = mid - 1; }
    return lo + 1;
  };
  const add = (sev, code, line, msg) => diags.push({ sev, code, line, msg });
  const noComments = s => s.split('\n').filter(l => !/^\s*#/.test(l)).join(' ').trim();

  // A top-level statement that is not a when/proc block (brace-less)
  const checkTop = (a, b) => {
    const raw = src.slice(a, b);
    const st = noComments(raw);
    if (st && !/^(when|proc)\b/.test(st)) {
      const first = a + Math.max(0, raw.search(/\S/));
      add('warning', 'W-TOPLEVEL', lineOf(first),
        `"${st.split(/\s+/)[0]}" is outside any event; the top level should contain only when and proc blocks`);
    }
  };

  // Top-level statement that carries brace blocks: header + last block is the body
  let stmt = { header: '', blocks: [] };
  let stmtStart = 0;
  const finishStmt = endPos => {
    if (!stmt.blocks.length) return;
    const h = stmt.header;
    const b = stmt.blocks[stmt.blocks.length - 1];
    const closePos = b.closePos == null ? endPos : b.closePos;
    const blk = { type: 'other', pos: b.pos, line: b.line, closePos, endLine: lineOf(closePos), event: null, priority: null, name: null, header: h };
    if (/^when\b/.test(h)) {
      const m = /^when\s+(\S+)(?:\s+priority\s+(\S+))?$/.exec(h);
      if (!m) {
        add('error', 'E-WHEN', b.line, `Malformed when header "${h}". Expected: when EVENT [priority N] {`);
      } else {
        blk.type = 'when'; blk.event = m[1]; blk.priority = m[2] == null ? null : m[2];
        if (m[2] !== undefined && !/^\d+$/.test(m[2]))
          add('error', 'E-WHEN', b.line, `Priority must be a number, found "${m[2]}"`);
        if (!KNOWN_EVENTS.has(m[1])) {
          const up = m[1].toUpperCase();
          if (KNOWN_EVENTS.has(up)) add('warning', 'W-EVENT', b.line, `Event names are case-sensitive: use ${up}`);
          else add('warning', 'W-EVENT', b.line, `Unknown event "${m[1]}" (not in the built-in list; check the spelling and your TMOS version)`);
        }
      }
    } else if (/^proc\s/.test(h)) {
      const pm = /^proc\s+(\S+)/.exec(h);
      blk.type = 'proc'; blk.name = pm ? pm[1] : '?';
      procs.add(blk.name);
    } else {
      add('warning', 'W-TOPLEVEL', b.line,
        h ? `"${h.split(/\s+/)[0]}" block outside any event; the top level should contain only when and proc blocks`
          :'Brace block outside any event; the top level should contain only when and proc blocks');
    }
    blocks.push(blk);
  };

  const stack = [];
  const n = src.length;
  let i = 0, cmdStart = true, wordStart = true;

  while (i < n) {
    const c = src[i];
    const top = stack.length ? stack[stack.length - 1] : null;

    // inside "..."
    if (top && top.ch === '"') {
      if (c === '\\') { i += 2; continue; }
      if (c === '"') { stack.pop(); cmdStart = false; wordStart = false; }
      else if (c === '[') { stack.push({ ch: '[', pos: i }); cmdStart = true; wordStart = true; }
      i++; continue;
    }
    if (c === '\\') { i += 2; cmdStart = false; wordStart = false; continue; }
    if (c === '#' && cmdStart) { const e = src.indexOf('\n', i); i = e < 0 ? n : e; continue; }
    if (c === '\n' || c === ';') {
      cmdStart = true; wordStart = true;
      if (!stack.length) {
        if (stmt.blocks.length) finishStmt(i);
        else checkTop(stmtStart, i);
        stmt = { header: '', blocks: [] };
        stmtStart = i + 1;
      }
      i++; continue;
    }
    if (c === ' ' || c === '\t' || c === '\r') { wordStart = true; i++; continue; }
    if (c === '$' && src[i + 1] === '{') {
      const e = src.indexOf('}', i + 2); i = e < 0 ? n : e + 1;
      cmdStart = false; wordStart = false; continue;
    }
    if (c === '"') {
      if (wordStart) stack.push({ ch: '"', pos: i });
      cmdStart = false; wordStart = false; i++; continue;
    }
    if (c === '{') {
      if (!stack.length) {
        if (!stmt.blocks.length) stmt.header = noComments(src.slice(stmtStart, i));
        stmt.blocks.push({ pos: i, line: lineOf(i), closePos: null });
      }
      stack.push({ ch: '{', pos: i });
      cmdStart = true; wordStart = true; i++; continue;
    }
    if (c === '}') {
      if (!stack.length) {
        add('error', 'E-BRACE', lineOf(i), "Unexpected '}' with no matching '{'");
      } else if (stack[stack.length - 1].ch !== '{') {
        const t = stack[stack.length - 1];
        add('error', 'E-BRACE', lineOf(i), `'}' found while '${t.ch}' from line ${lineOf(t.pos)} is still open`);
      } else {
        stack.pop();
        if (!stack.length && stmt.blocks.length) stmt.blocks[stmt.blocks.length - 1].closePos = i;
      }
      cmdStart = false; wordStart = false; i++; continue;
    }
    if (c === '[') { stack.push({ ch: '[', pos: i }); cmdStart = true; wordStart = true; i++; continue; }
    if (c === ']') {
      if (top && top.ch === '[') stack.pop();
      else if (!top) add('error', 'E-BRACKET', lineOf(i), "Unexpected ']' with no matching '['");
      cmdStart = false; wordStart = false; i++; continue;
    }
    cmdStart = false; wordStart = false; i++;
  }

  // End of file
  for (const t of stack) {
    if (t.ch === '{') add('error', 'E-BRACE', lineOf(t.pos), "Unclosed '{' (missing closing brace)");
    else if (t.ch === '[') add('error', 'E-BRACKET', lineOf(t.pos), "Unclosed '[' (missing closing bracket)");
    else add('error', 'E-QUOTE', lineOf(t.pos), 'Unclosed double quote "');
  }
  if (!stack.length) {
    if (stmt.blocks.length) finishStmt(n);
    else checkTop(stmtStart, n);
  } else if (stmt.blocks.length) {
    finishStmt(n);
  }

  // Event-body checks
  const NS_RE = /\b(HTTP|CLIENTSSL|SERVERSSL|SSL|TCP|IP|LB|STREAM|ACCESS|PERSIST)::([A-Za-z_][\w-]*)/g;
  for (const b of blocks) {
    if (b.type === 'other') continue;
    const lines = src.slice(b.pos + 1, b.closePos == null ? n : b.closePos).split('\n');
    for (let k = 0; k < lines.length; k++) {
      const raw = lines[k], t = raw.trim(), ln = b.line + k;
      if (!t || t[0] === '#') continue;

      for (const m of raw.matchAll(NS_RE)) {
        const ns = m[1], sub = m[2];
        if (b.type === 'when') {
          const ev = b.event;
          if (ns === 'HTTP' && !ev.startsWith('HTTP_'))
            add('warning', 'W-CONTEXT', ln, `HTTP::${sub} only works in HTTP_* events, but it is used in ${ev}`);
          if (ns === 'CLIENTSSL' && !ev.startsWith('CLIENTSSL_'))
            add('warning', 'W-CONTEXT', ln, `CLIENTSSL::${sub} only works in CLIENTSSL_* events, but it is used in ${ev}`);
          if (ns === 'SERVERSSL' && !ev.startsWith('SERVERSSL_'))
            add('warning', 'W-CONTEXT', ln, `SERVERSSL::${sub} only works in SERVERSSL_* events, but it is used in ${ev}`);
        }
        if (SUBCOMMANDS[ns] && !SUBCOMMANDS[ns].includes(sub))
          add('info', 'I-SUBCMD', ln, `${ns}::${sub} is not in the built-in subcommand list; check the spelling`);
      }

      if (/\bHTTP::(redirect|respond)\b/.test(raw) && !/\breturn\b/.test(raw)) {
        let j = k + 1;
        while (j < lines.length && (!lines[j].trim() || lines[j].trim()[0] === '#')) j++;
        const nxt = j < lines.length ? lines[j].trim() : '';
        if (!/^(return\b|\}|else\b|elseif\b)/.test(nxt) && !/\breturn\b/.test(nxt))
          add('info', 'I-RETURN', ln, 'HTTP::redirect / HTTP::respond is usually followed by "return"; later commands still run otherwise');
      }

      // only check statement starts: the previous code line must end a command
      let p = k - 1;
      while (p >= 0 && (!lines[p].trim() || lines[p].trim()[0] === '#')) p--;
      const prevLine = p >= 0 ? lines[p].trim() : '{';
      const atStart = /[{};]$/.test(prevLine) && !/\\$/.test(prevLine);
      if (atStart) {
        const mm = /^([A-Za-z_][\w-]*)(?![\w:-])/.exec(t);
        if (mm) {
          const w = mm[1];
          if (!KNOWN_CMDS.has(w) && !procs.has(w) && !KNOWN_EVENTS.has(w))
            add('info', 'I-CMD', ln, `Unknown command "${w}": not a built-in Tcl or iRule command, and no proc with that name in this file`);
        }
      }
    }
  }

  // Duplicate events
  const seen = new Map();
  for (const b of blocks) if (b.type === 'when') {
    if (!seen.has(b.event)) seen.set(b.event, []);
    seen.get(b.event).push(b);
  }
  for (const [ev, arr] of seen) {
    if (arr.length < 2) continue;
    const pr = arr.map(b => b.priority == null ? '0' : b.priority);
    const dup = new Set(pr).size < pr.length;
    add(dup ? 'warning' : 'info', dup ? 'W-DUP-EVENT' : 'I-DUP-EVENT', arr[1].line,
      `Event ${ev} is defined ${arr.length} times ` + (dup
        ? 'with the same priority, which can conflict'
        : 'with different priorities (valid when intended)'));
  }

  if (src.trim() && !blocks.some(b => b.type === 'when'))
    add('info', 'I-NOEVENT', 1, 'No when blocks found: an iRule needs at least one event');

  const RANK = { error: 0, warning: 1, info: 2 };
  diags.sort((a, b) => a.line - b.line || RANK[a.sev] - RANK[b.sev]);
  return { diags, blocks, procs: [...procs] };
}
