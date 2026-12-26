// Restaurants and offers follow the order the admin chose (priority number, highest first).
// Run from inside your DB folder (the one that contains "src"):   node fix_priority_web.js
// Makes a .bak copy of the file it changes. Safe to run twice.

const fs = require('fs');
const path = require('path');
if (!fs.existsSync('src')) {
  console.log('Wrong folder. Open the DB folder (the one that contains "src" and package.json) and run again.');
  process.exit(1);
}
const file = path.join('src', 'lib', 'catalog.ts');
const original = fs.readFileSync(file, 'utf8');
const crlf = (original.match(/\r\n/g) || []).length > (original.match(/(?<!\r)\n/g) || []).length;
let text = original.replace(/\r\n/g, '\n');
let done = 0, failed = 0;

const edits = [
  ["supabase.from('restaurants').select('*').order('created_at').order('sort_order'),",
   "supabase.from('restaurants').select('*').order('priority', { ascending: false }).order('created_at').order('sort_order'),", 'restaurants'],
  ["supabase.from('offers').select('*').order('sort_order'),",
   "supabase.from('offers').select('*').order('priority', { ascending: false }).order('sort_order'),", 'offers'],
];
for (const [find, replace, label] of edits) {
  if (text.includes(replace)) { console.log('already done: ' + label); continue; }
  if (text.split(find).length - 1 !== 1) { console.log('NOT FOUND:    ' + label); failed++; continue; }
  text = text.replace(find, () => replace);
  console.log('changed:      ' + label);
  done++;
}
if (done) {
  if (!fs.existsSync(file + '.bak')) fs.copyFileSync(file, file + '.bak');
  fs.writeFileSync(file, crlf ? text.replace(/\n/g, '\r\n') : text, 'utf8');
}
console.log(`\nDone. changed ${done}, problems ${failed}.`);
