// Hides the review feature (reviews were only saved on the phone, never in the database).
// Run from inside the directbite_flutter folder:   node hide_reviews.js
// Makes a .bak copy of every file it changes. Safe to run twice.

const fs = require('fs');
const path = require('path');

const base = path.join('lib', 'app');
if (!fs.existsSync(base)) {
  console.log('Wrong folder. Open the directbite_flutter folder (the one with pubspec.yaml) and run again.');
  process.exit(1);
}

const changes = [
  // 1. Never ask the customer to rate an order, never show an old local rating.
  ['data/models/order.dart',
    /  bool get hasReview => rating != null;\r?\n  bool get needsReviewPrompt => isDelivered && !hasReview && !reviewDismissed;/,
    '  // Reviews are switched off until they can be saved in the database.\n  bool get hasReview => false;\n  bool get needsReviewPrompt => false;',
    'Reviews are switched off until'],
  // 2. Never change a restaurant's displayed rating from phone-only reviews.
  ['services/order_service.dart',
    /  double\? effectiveRating\(String slug, double baseRating\) \{[\s\S]*?\r?\n  \}\r?\n/,
    '  double? effectiveRating(String slug, double baseRating) {\n    // Only the real rating from the database is shown.\n    return null;\n  }\n',
    'Only the real rating from the database'],
];

let done = 0, skipped = 0, failed = 0;
for (const [rel, find, replace, marker] of changes) {
  const file = path.join(base, ...rel.split('/'));
  if (!fs.existsSync(file)) { console.log('MISSING FILE:', rel); failed++; continue; }
  let text = fs.readFileSync(file, 'utf8');
  if (text.includes(marker)) { console.log('already done: ' + rel); skipped++; continue; }
  const matches = text.match(new RegExp(find.source, 'g')) || [];
  if (matches.length !== 1) { console.log(`NOT FOUND / not unique (${matches.length}): ${rel}`); failed++; continue; }
  if (!fs.existsSync(file + '.bak')) fs.copyFileSync(file, file + '.bak');
  const crlf = text.includes('\r\n');
  text = text.replace(find, () => (crlf ? replace.replace(/\n/g, '\r\n') : replace));
  fs.writeFileSync(file, text, 'utf8');
  console.log('changed:      ' + rel);
  done++;
}
console.log(`\nDone. changed ${done}, already done ${skipped}, problems ${failed}.`);
