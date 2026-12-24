// Removes the "Database connection test" debug page from the app.
// Run from inside the directbite_flutter folder:   node remove_dbtest.js
// The page is moved to a folder called removed_backup (nothing is lost). Safe to run twice.

const fs = require('fs');
const path = require('path');

const base = path.join('lib', 'app');
if (!fs.existsSync(base)) {
  console.log('Wrong folder. Open the directbite_flutter folder (the one with pubspec.yaml) and run again.');
  process.exit(1);
}

function edit(rel, find, replace, label) {
  const file = path.join(base, ...rel.split('/'));
  let text = fs.readFileSync(file, 'utf8');
  const matches = text.match(new RegExp(find.source, 'g')) || [];
  if (matches.length === 0) { console.log('already done: ' + label); return; }
  if (matches.length > 1) { console.log('FOUND MORE THAN ONCE (skipped): ' + label); return; }
  if (!fs.existsSync(file + '.bak')) fs.copyFileSync(file, file + '.bak');
  fs.writeFileSync(file, text.replace(find, () => replace), 'utf8');
  console.log('changed:      ' + label);
}

edit('routes/app_pages.dart',
  /import '\.\.\/modules\/debug\/views\/db_test_view\.dart';\r?\n/, '', 'app_pages.dart (import)');
edit('routes/app_pages.dart',
  /    GetPage\(\r?\n      name: AppRoutes\.dbTest,[\s\S]*?\r?\n    \),\r?\n/, '', 'app_pages.dart (route)');
edit('routes/app_routes.dart',
  /  static const dbTest = '\/db-test';\r?\n/, '', 'app_routes.dart');

const debugDir = path.join(base, 'modules', 'debug');
if (fs.existsSync(debugDir)) {
  const target = path.join('removed_backup', 'debug');
  fs.mkdirSync('removed_backup', { recursive: true });
  fs.rmSync(target, { recursive: true, force: true });
  fs.renameSync(debugDir, target);
  console.log('moved:        lib/app/modules/debug  ->  removed_backup/debug');
} else {
  console.log('already done: debug folder');
}
console.log('\nDone.');
