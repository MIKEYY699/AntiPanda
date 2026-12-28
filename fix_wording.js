// Removes the "demo" wording and hides the fake notification bell.
// Run from inside the directbite_flutter folder:   node fix_wording.js
// It makes a .bak copy of every file it changes. Safe to run twice.

const fs = require('fs');
const path = require('path');

const base = path.join('lib', 'app');
if (!fs.existsSync(base)) {
  console.log('Wrong folder. Open the directbite_flutter folder (the one with pubspec.yaml) and run again.');
  process.exit(1);
}

// [file, text to find (string or RegExp), replacement]
const changes = [
  ['modules/orders/views/orders_view.dart',
    'This removes locally saved demo orders from this device.',
    'This clears your order list on this device. Orders already placed with restaurants are not affected.'],
  ['modules/order/views/order_success_view.dart',
    'This screen opens after you place a local demo order. ',
    'This screen opens after you place an order. '],
  ['modules/order/views/order_success_view.dart',
    'Live tracking is unavailable for this locally saved demo order.',
    'Live tracking is unavailable for this order.'],
  ['modules/menu/views/menu_view.dart',
    'The demo catalogue could not find this restaurant. ',
    'We could not find this restaurant. It may be closed or no longer listed. '],
  ['modules/cart/views/cart_view.dart',
    'Add a few dishes from the sample catalogue. Favourites, ',
    'Add a few dishes from a restaurant. Favourites, '],
  ['modules/cart/widgets/payment_selector.dart',
    'Nothing is charged online in this demo.',
    'Nothing is charged online. You pay the restaurant when your order arrives.'],
  ['modules/home/views/browse_view.dart',
    'stores across the sample catalogue. ',
    'stores available. '],
  ['shared/widgets/app_footer.dart',
    'come from the sample catalogue. ',
    'are set by each restaurant. '],
  ['shared/widgets/app_footer.dart',
    /Orders, favourites and addresses are stored on this device only[^']*/,
    'Your favourites and addresses are saved on this device only.'],
  ['shared/sheets/notifications_sheet.dart',
    'Orders placed in this demo are saved on this device.',
    'Order updates will appear here.'],
  // hides the notification bell (it only ever showed "You're all caught up")
  ['shared/widgets/app_top_bar.dart',
    'this.showNotifications = true,',
    'this.showNotifications = false,'],
];

let done = 0, skipped = 0, failed = 0;
for (const [rel, find, replace] of changes) {
  const file = path.join(base, ...rel.split('/'));
  if (!fs.existsSync(file)) { console.log('MISSING FILE:', rel); failed++; continue; }
  let text = fs.readFileSync(file, 'utf8');
  const count = typeof find === 'string' ? text.split(find).length - 1 : (text.match(new RegExp(find.source, 'g')) || []).length;
  if (count === 0) {
    const already = typeof replace === 'string' && text.includes(replace);
    console.log((already ? 'already done: ' : 'NOT FOUND:    ') + rel);
    already ? skipped++ : failed++;
    continue;
  }
  if (count > 1) { console.log('FOUND MORE THAN ONCE (skipped):', rel); failed++; continue; }
  if (!fs.existsSync(file + '.bak')) fs.copyFileSync(file, file + '.bak');
  text = typeof find === 'string' ? text.replace(find, () => replace) : text.replace(find, () => replace);
  fs.writeFileSync(file, text, 'utf8');
  console.log('changed:      ' + rel);
  done++;
}
console.log(`\nDone. changed ${done}, already done ${skipped}, problems ${failed}.`);
