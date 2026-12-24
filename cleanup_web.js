// Customer web app clean-up. Run from inside your DB folder:   node cleanup_web.js
// (put DealsBento.new.tsx in the same folder first)
//  1. Home page deals now come from real restaurant offers (no made-up deals)
//  2. Removes the two third-party "rocket.new" scripts from layout.tsx
//  3. Removes the fake notification bell
//  4. Removes the /db-test debug page
//  5. Moves old backup files (*.old.tsx, *.bak) out of the project
//  6. Replaces the .env placeholder keys (dummy Supabase URL, OpenAI, Stripe...) with a clean file
//  7. Footer: removes the made-up company name
// Nothing is deleted: removed things go to a folder called DB_removed_backup next to your DB folder.
// Safe to run twice.

const fs = require('fs');
const path = require('path');

if (!fs.existsSync('src')) {
  console.log('Wrong folder. Open the DB folder (the one that contains "src" and package.json) and run again.');
  process.exit(1);
}
const backupRoot = path.resolve('..', 'DB_removed_backup');
let done = 0, skipped = 0, failed = 0;

function readNorm(file) {
  const original = fs.readFileSync(file, 'utf8');
  const crlf = (original.match(/\r\n/g) || []).length > (original.match(/(?<!\r)\n/g) || []).length;
  return { text: original.replace(/\r\n/g, '\n'), crlf };
}
function write(file, text, crlf) { fs.writeFileSync(file, crlf ? text.replace(/\n/g, '\r\n') : text, 'utf8'); }
function backupCopy(file, name) {
  fs.mkdirSync(backupRoot, { recursive: true });
  const target = path.join(backupRoot, name);
  if (!fs.existsSync(target)) fs.copyFileSync(file, target);
}
function ok(msg) { done++; console.log('changed:      ' + msg); }
function already(msg) { skipped++; console.log('already done: ' + msg); }
function bad(msg) { failed++; console.log('PROBLEM:      ' + msg); }

// 1. Real deals -------------------------------------------------------------
{
  const src = 'DealsBento.new.tsx';
  const dest = path.join('src', 'app', 'components', 'DealsBento.tsx');
  if (!fs.existsSync(dest)) bad('src/app/components/DealsBento.tsx not found');
  else {
    const current = fs.readFileSync(dest, 'utf8');
    if (current.includes('const deals = useMemo')) already('real deals section');
    else if (!fs.existsSync(src)) bad('DealsBento.new.tsx is not in this folder. Copy it next to this script and run again.');
    else {
      backupCopy(dest, 'DealsBento.tsx.old');
      fs.copyFileSync(src, dest);
      ok('home page deals are now real');
    }
  }
}

// 2. Third-party scripts in layout.tsx --------------------------------------
{
  const file = path.join('src', 'app', 'layout.tsx');
  const { text, crlf } = readNorm(file);
  const a = text.indexOf('        {/* Rocket builder preview/analytics scripts');
  const b = text.indexOf('      </body>');
  if (a === -1) { /rocket/i.test(text) ? bad('layout.tsx: could not find the script block') : already('third-party scripts removed'); }
  else if (b === -1 || b < a) bad('layout.tsx: unexpected layout');
  else {
    backupCopy(file, 'layout.tsx.old');
    write(file, text.slice(0, a).replace(/\s+$/, '') + '\n' + text.slice(b), crlf);
    ok('removed third-party scripts from layout.tsx');
  }
}

// 3. Notification bell -------------------------------------------------------
{
  const file = path.join('src', 'components', 'Topbar.tsx');
  const { text, crlf } = readNorm(file);
  const startMark = '            <div className="relative">\n              <button\n                type="button"\n                onClick={() => setNotificationsOpen((v) => !v)}';
  const endMark = '            <Link\n              href="/cart-and-checkout"';
  const a = text.indexOf(startMark);
  const b = text.indexOf(endMark);
  if (a === -1) { text.includes('setNotificationsOpen') ? bad('Topbar.tsx: could not find the bell') : already('notification bell removed'); }
  else if (b === -1 || b < a) bad('Topbar.tsx: unexpected layout');
  else {
    backupCopy(file, 'Topbar.tsx.old');
    let t = text.slice(0, a) + text.slice(b);
    t = t.replace(/^  const \[notificationsOpen, setNotificationsOpen\] = useState\(false\);\n/m, '');
    t = t.replace(', Bell,', ',');
    write(file, t, crlf);
    ok('removed the fake notification bell');
  }
}

// 4. Debug page --------------------------------------------------------------
{
  const dir = path.join('src', 'app', 'db-test');
  if (fs.existsSync(dir)) {
    fs.mkdirSync(backupRoot, { recursive: true });
    const target = path.join(backupRoot, 'db-test');
    fs.rmSync(target, { recursive: true, force: true });
    fs.renameSync(dir, target);
    ok('moved the /db-test debug page out of the app');
  } else already('/db-test removed');
}

// 5. Old backup files ----------------------------------------------------------
{
  let moved = 0;
  const walk = (dir) => {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
      const full = path.join(dir, entry.name);
      if (entry.isDirectory()) walk(full);
      else if (/\.old\.(tsx?|ts)$/.test(entry.name) || /\.bak$/.test(entry.name)) {
        fs.mkdirSync(path.join(backupRoot, 'old_files'), { recursive: true });
        const flat = full.split(path.sep).join('__');
        fs.renameSync(full, path.join(backupRoot, 'old_files', flat));
        moved++;
      }
    }
  };
  walk('src');
  moved ? ok(`moved ${moved} old backup files out of src`) : already('no old backup files in src');
}

// 6. .env placeholders ---------------------------------------------------------
{
  const file = '.env';
  if (fs.existsSync(file)) {
    const { text, crlf } = readNorm(file);
    if (/dummykey|dummy\.supabase|your-openai|OPENAI_API_KEY/i.test(text)) {
      backupCopy(file, 'env.old');
      const site = (text.match(/^NEXT_PUBLIC_SITE_URL=.*$/m) || [''])[0];
      const clean = '# Real settings live in .env.local (and in your hosting dashboard when the app goes online).\n' +
                    '# Nothing secret belongs in this file.\n' + (site ? '\n' + site + '\n' : '');
      write(file, clean, crlf);
      ok('.env cleaned (fake keys removed)');
    } else already('.env clean');
  } else already('.env not present');
}

// 7. Footer company name -------------------------------------------------------
{
  const file = path.join('src', 'components', 'Footer.tsx');
  const { text, crlf } = readNorm(file);
  const find = '© 2026 DirectBite Technologies (Pvt) Ltd. Lahore, Pakistan.';
  if (text.includes(find)) {
    backupCopy(file, 'Footer.tsx.old');
    write(file, text.replace(find, '© 2026 DirectBite.'), crlf);
    ok('footer: removed made-up company name');
  } else already('footer');
}

// leave no loose copy in the project
if (fs.existsSync('DealsBento.new.tsx') && fs.existsSync(path.join('src','app','components','DealsBento.tsx')) &&
    fs.readFileSync(path.join('src','app','components','DealsBento.tsx'), 'utf8').includes('const deals = useMemo')) {
  fs.mkdirSync(backupRoot, { recursive: true });
  fs.renameSync('DealsBento.new.tsx', path.join(backupRoot, 'DealsBento.new.tsx'));
}

console.log(`\nDone. changed ${done}, already done ${skipped}, problems ${failed}.`);
console.log('Removed files are in: ' + backupRoot);
