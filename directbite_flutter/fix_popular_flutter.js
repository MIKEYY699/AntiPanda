// Flutter customer app: "Popular dishes" now shows the dishes restaurant owners marked "Popular dish"
// in the owner app (before it showed a fixed list with made-up ratings).
// Run from inside the directbite_flutter folder:   node fix_popular_flutter.js
// Makes a .bak copy of every file it changes. Safe to run twice.

const fs = require('fs');
const path = require('path');
const base = path.join('lib', 'app');
if (!fs.existsSync(base)) {
  console.log('Wrong folder. Open the directbite_flutter folder (the one with pubspec.yaml) and run again.');
  process.exit(1);
}
let done = 0, skipped = 0, failed = 0;

function load(rel) {
  const file = path.join(base, ...rel.split('/'));
  if (!fs.existsSync(file)) return null;
  const original = fs.readFileSync(file, 'utf8');
  const crlf = (original.match(/\r\n/g) || []).length > (original.match(/(?<!\r)\n/g) || []).length;
  return { file, crlf, text: original.replace(/\r\n/g, '\n') };
}
function save(f, text) {
  if (!fs.existsSync(f.file + '.bak')) fs.copyFileSync(f.file, f.file + '.bak');
  fs.writeFileSync(f.file, f.crlf ? text.replace(/\n/g, '\r\n') : text, 'utf8');
}

// 1. build the list from real menus
{
  const rel = 'data/repositories/demo_repository.dart';
  const f = load(rel);
  if (!f) { console.log('MISSING FILE: ' + rel); failed++; }
  else if (f.text.includes('dishes owners marked')) { skipped++; console.log('already done: repository'); }
  else {
    const startMark = "    popularDishes.assignAll(\n      popularRows.map((row) {";
    const endMark = "    offers.assignAll(\n      offerRows.map(";
    const a = f.text.indexOf(startMark), b = f.text.indexOf(endMark);
    if (a === -1 || b === -1 || b < a) { failed++; console.log('NOT FOUND:    repository (popular dishes block)'); }
    else {
      const block =
`    // Popular dishes = dishes owners marked "Popular dish" in the owner app.
    final popular = <Dish>[];
    for (final restaurant in restaurants) {
      if (restaurant.isClosed) continue;
      final items = menus[restaurant.id]?.items ?? const <MenuItemModel>[];
      for (final item in items) {
        if (!item.popular || item.stock == 'out') continue;
        popular.add(
          Dish(
            id: item.id,
            name: item.name,
            restaurant: restaurant.name,
            restaurantSlug: restaurant.slug,
            price: item.price,
            promoPrice: item.promoPrice,
            image: item.image,
            alt: item.alt.isEmpty ? item.name : item.alt,
            rating: 0, // no real dish ratings exist, so none are shown
            orders: '',
          ),
        );
      }
    }
    popularDishes.assignAll(popular.take(12));

`;
      let text = f.text.slice(0, a) + block + f.text.slice(b);
      text = text.replace("    final popularRows = results[5] as List<dynamic>;\n", '');
      save(f, text);
      done++; console.log('changed:      repository: popular dishes from real menus');
    }
  }
}

// 2. hide the rating badge when there is no real rating
{
  const rel = 'modules/home/widgets/popular_dishes.dart';
  const f = load(rel);
  const find = "                  Positioned(\n                    top: 8,\n                    left: 8,\n";
  const replace = "                  if (dish.rating > 0)\n                    Positioned(\n                    top: 8,\n                    left: 8,\n";
  if (!f) { console.log('MISSING FILE: ' + rel); failed++; }
  else if (f.text.includes(replace)) { skipped++; console.log('already done: dish card'); }
  else if (f.text.split(find).length - 1 !== 1) { failed++; console.log('NOT FOUND:    dish card'); }
  else { save(f, f.text.replace(find, () => replace)); done++; console.log('changed:      dish card: hide empty rating'); }
}

console.log(`\nDone. changed ${done}, already done ${skipped}, problems ${failed}.`);
