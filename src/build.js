// Builds the single-file app: node src/build.js <examples folder (with .tcl files and README.md)> <output html>
const fs = require('fs'), path = require('path');
const repo = process.argv[2], out = process.argv[3];
const dir = __dirname;

// Descriptions and event lists come from the repo's README index table
const readme = fs.readFileSync(path.join(repo, 'README.md'), 'utf8');
const meta = {}, order = [];
for (const line of readme.split(/\r?\n/)) {
  const m = /^\|\s*`([^`]+\.tcl)`\s*\|\s*(.*?)\s*\|\s*(.*?)\s*\|\s*$/.exec(line);
  if (m) { meta[m[1]] = { desc: m[2].replace(/`/g, ''), events: m[3].replace(/`/g, '') }; order.push(m[1]); }
}
const files = fs.readdirSync(repo).filter(f => f.endsWith('.tcl')).sort((a, b) => {
  const ia = order.indexOf(a), ib = order.indexOf(b);
  return (ia < 0 ? 1e6 : ia) - (ib < 0 ? 1e6 : ib) || a.localeCompare(b);
});
const examples = files.map(f => ({
  file: f,
  desc: (meta[f] || {}).desc || '',
  events: (meta[f] || {}).events || '',
  code: fs.readFileSync(path.join(repo, f), 'utf8').replace(/\r\n?/g, '\n')
}));

// Escape "<" and the two JS line separators so the JSON is safe inside a <script> block
const LS = String.fromCharCode(0x2028), PS = String.fromCharCode(0x2029);
const json = JSON.stringify(examples)
  .split('<').join('\\u003c')
  .split(LS).join('\\u2028')
  .split(PS).join('\\u2029');
const safe = s => s.replace(/<\/(script)/gi, '<\\/$1');

const read = f => fs.readFileSync(path.join(dir, f), 'utf8');
const html = read('template.html')
  .replace('/*@@EXAMPLES@@*/', () => 'const EXAMPLES = ' + json + ';')
  .replace('/*@@CORE@@*/', () => safe(read('core.js')))
  .replace('/*@@UI@@*/', () => safe(read('ui.js')));

fs.writeFileSync(out, html, 'utf8');
console.log('wrote', out, (html.length / 1024).toFixed(1) + ' KB,', examples.length, 'examples');
