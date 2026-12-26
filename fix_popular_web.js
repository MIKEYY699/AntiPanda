// Customer web app: "Popular dishes" now shows the dishes restaurant owners marked "Popular dish"
// in the owner app (before it showed a fixed list with made-up ratings and order counts).
// Run from inside your DB folder (the one that contains "src"):   node fix_popular_web.js
// Makes a .bak copy of every file it changes. Safe to run twice.

const fs = require('fs');
const path = require('path');
if (!fs.existsSync('src')) {
  console.log('Wrong folder. Open the DB folder (the one that contains "src" and package.json) and run again.');
  process.exit(1);
}
let done = 0, skipped = 0, failed = 0;

function load(rel) {
  const file = path.join('src', ...rel.split('/'));
  if (!fs.existsSync(file)) return null;
  const original = fs.readFileSync(file, 'utf8');
  const crlf = (original.match(/\r\n/g) || []).length > (original.match(/(?<!\r)\n/g) || []).length;
  return { file, crlf, text: original.replace(/\r\n/g, '\n') };
}
function save(f, text) {
  if (!fs.existsSync(f.file + '.bak')) fs.copyFileSync(f.file, f.file + '.bak');
  fs.writeFileSync(f.file, f.crlf ? text.replace(/\n/g, '\r\n') : text, 'utf8');
}
function edit(rel, find, replace, label) {
  const f = load(rel);
  if (!f) { console.log('MISSING FILE: ' + rel); failed++; return; }
  const count = f.text.split(find).length - 1;
  // A replacement that is empty means "delete this text": it is done when the text is gone.
  const alreadyDone = replace === '' ? count === 0 : f.text.includes(replace);
  if (alreadyDone) { skipped++; console.log('already done: ' + label); return; }
  if (count === 0) { failed++; console.log('NOT FOUND:    ' + label + '  (' + rel + ')'); return; }
  if (count > 1) { failed++; console.log('FOUND MORE THAN ONCE (skipped): ' + label); return; }
  save(f, f.text.replace(find, () => replace));
  done++; console.log('changed:      ' + label);
}

const C = 'lib/catalog.ts';
edit(C, "offs, dishes, coups, pays] = await Promise.all([", "offs, coups, pays] = await Promise.all([", 'catalog: no seed table (names)');
edit(C, "    supabase.from('popular_dishes').select('*, restaurants(name, slug)').order('sort_order'),\n", "", 'catalog: no seed table (query)');

{
  const f = load(C);
  const startMark = "  const popularDishes: Dish[] = rows(dishes, 'popular dishes').map((d) => ({";
  const endMark = "  return {\n    categories:";
  const a = f.text.indexOf(startMark), b = f.text.indexOf(endMark);
  if (a === -1) {
    f.text.includes('marked "Popular dish"') ? (skipped++, console.log('already done: catalog: popular dishes from real menus'))
                                              : (failed++, console.log('NOT FOUND:    catalog: popular dishes block'));
  } else if (b === -1 || b < a) { failed++; console.log('PROBLEM: unexpected catalog layout'); }
  else {
    const block =
`  // Popular dishes = the dishes restaurant owners marked "Popular dish" in the owner app.
  const popularDishes: Dish[] = [];
  for (const r of restaurants) {
    if (r.status === 'closed') continue;
    for (const item of menus[r.id]?.items ?? []) {
      if (!item.popular || item.stock === 'out') continue;
      popularDishes.push({
        id: item.id,
        name: item.name,
        restaurant: r.name,
        restaurantSlug: r.slug,
        price: item.price,
        promoPrice: item.promoPrice,
        image: item.image || NO_IMAGE,
        alt: item.alt || item.name,
        rating: 0, // no real dish ratings exist, so none are shown
        orders: '',
      });
    }
  }
  popularDishes.splice(12);

`;
    save(f, f.text.slice(0, a) + block + f.text.slice(b));
    done++; console.log('changed:      catalog: popular dishes from real menus');
  }
}

edit('app/components/PopularDishes.tsx',
`                <p className="mt-1.5 flex items-center gap-1 text-xs font-semibold">
                  <Star size={12} className="fill-warning text-warning" />
                  <span className="tabular">{dish.rating.toFixed(1)}</span>
                  <span className="font-medium text-muted-foreground">· {dish.orders}</span>
                </p>`,
`                {dish.rating > 0 && (
                  <p className="mt-1.5 flex items-center gap-1 text-xs font-semibold">
                    <Star size={12} className="fill-warning text-warning" />
                    <span className="tabular">{dish.rating.toFixed(1)}</span>
                    {dish.orders && <span className="font-medium text-muted-foreground">· {dish.orders}</span>}
                  </p>
                )}`, 'card: hide empty rating');

console.log(`\nDone. changed ${done}, already done ${skipped}, problems ${failed}.`);
