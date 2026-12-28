// 1. Restaurants and offers are shown in the order the admin chose (priority number, highest first).
// 2. The big deal banner on the home screen now shows a REAL restaurant offer
//    (before it was always "Smash House Burgers" with a made-up countdown to midnight).
// Run from inside the directbite_flutter folder:   node fix_priority.js
// Makes a .bak copy of every file it changes. Safe to run twice.

const fs = require('fs');
const path = require('path');

const base = path.join('lib', 'app');
if (!fs.existsSync(base)) {
  console.log('Wrong folder. Open the directbite_flutter folder (the one with pubspec.yaml) and run again.');
  process.exit(1);
}
let done = 0, skipped = 0, failed = 0;

function edit(rel, find, replace, label) {
  const file = path.join(base, ...rel.split('/'));
  if (!fs.existsSync(file)) { console.log('MISSING FILE: ' + rel); failed++; return; }
  const original = fs.readFileSync(file, 'utf8');
  const crlf = (original.match(/\r\n/g) || []).length > (original.match(/(?<!\r)\n/g) || []).length;
  let text = original.replace(/\r\n/g, '\n');
  if (text.includes(replace)) { skipped++; console.log('already done: ' + label); return; }
  const count = text.split(find).length - 1;
  if (count === 0) { failed++; console.log('NOT FOUND:    ' + label + '  (' + rel + ')'); return; }
  if (count > 1) { failed++; console.log('FOUND MORE THAN ONCE (skipped): ' + label); return; }
  if (!fs.existsSync(file + '.bak')) fs.copyFileSync(file, file + '.bak');
  text = text.replace(find, () => replace);
  fs.writeFileSync(file, crlf ? text.replace(/\n/g, '\r\n') : text, 'utf8');
  done++;
  console.log('changed:      ' + label);
}

// ---- Restaurant model gets a "priority" number
const R = 'data/models/restaurant.dart';
edit(R, "    this.offer,\n    this.opensAt,\n  });", "    this.offer,\n    this.opensAt,\n    this.priority = 0,\n  });", 'model: constructor');
edit(R, "  final String? opensAt;\n", "  final String? opensAt;\n  final int priority; // set by the admin: higher number = shown first\n", 'model: field');
edit(R, "      opensAt: json['opensAt'] as String?,\n    );", "      opensAt: json['opensAt'] as String?,\n      priority: (json['priority'] as num?)?.toInt() ?? 0,\n    );", 'model: from json');

// ---- Read it from the database, in the admin's order
const D = 'data/repositories/demo_repository.dart';
edit(D, "      opensAt: data['opens_at'] as String?,\n    );", "      opensAt: data['opens_at'] as String?,\n      priority: (data['priority'] as num?)?.toInt() ?? 0,\n    );", 'repository: read priority');
edit(D, "          .from('restaurants')\n          .select('*')\n          .order('created_at')", "          .from('restaurants')\n          .select('*')\n          .order('priority', ascending: false)\n          .order('created_at')", 'repository: restaurants in admin order');
edit(D, "client.from('offers').select('*').order('sort_order'),", "client\n          .from('offers')\n          .select('*')\n          .order('priority', ascending: false)\n          .order('sort_order'),", 'repository: offers in admin order');

// ---- Home screen
const H = 'modules/home/controllers/home_controller.dart';
edit(H, "      if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;\n      return b.rating.compareTo(a.rating);",
        "      if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;\n      if (a.priority != b.priority) return b.priority.compareTo(a.priority);\n      return b.rating.compareTo(a.rating);", 'home: deals follow priority');
edit(H, "  Offer? get heroOffer => repo.offers.firstOrNull;\n\n  Restaurant? get heroRestaurant => repo.smashHouse;",
`  // The big banner shows the best real deal: the first restaurant that has an offer.
  Restaurant? get heroRestaurant => dealRestaurants.firstOrNull;

  Offer? get heroOffer {
    final hero = heroRestaurant;
    if (hero == null) return null;
    final menuOffer = repo.menuFor(hero.id).offers.firstOrNull;
    if (menuOffer != null) return menuOffer;
    return Offer(
      id: 'hero-\${hero.id}',
      title: hero.offer ?? '',
      description: '',
      expiresIn: '',
      tone: 'primary',
    );
  }`, 'home: real hero deal');
edit(H, "  static int _recommendedSort(Restaurant a, Restaurant b) {\n    if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;",
        "  static int _recommendedSort(Restaurant a, Restaurant b) {\n    if (a.priority != b.priority) return b.priority.compareTo(a.priority);\n    if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;", 'home: recommended order follows priority');

// ---- No more fake countdown
edit('modules/home/widgets/deals_section.dart', "countdown: countdownToMidnight(),",
     "countdown: heroOffer.expiresIn.trim().isEmpty\n                        ? 'Available now'\n                        : heroOffer.expiresIn.trim(),", 'banner: real text instead of fake countdown');

console.log(`\nDone. changed ${done}, already done ${skipped}, problems ${failed}.`);
