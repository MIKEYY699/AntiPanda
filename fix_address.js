// Removes the fake starting address ("Home - Gulberg III, Lahore") from the customer web app.
// New customers start with NO address and add their own; checkout asks for one.
// Run from inside your DB folder (the one that contains "src"):   node fix_address.js
// Makes a .bak copy of every file it changes. Safe to run twice.

const fs = require('fs');
const path = require('path');

if (!fs.existsSync('src')) {
  console.log('Wrong folder. Open the DB folder (the one that contains "src" and package.json) and run again.');
  process.exit(1);
}

let done = 0, skipped = 0, failed = 0;

function edit(rel, find, replace, label) {
  const file = path.join('src', ...rel.split('/'));
  if (!fs.existsSync(file)) { console.log('MISSING FILE: ' + rel); failed++; return; }
  const original = fs.readFileSync(file, 'utf8');
  const crlf = (original.match(/\r\n/g) || []).length > (original.match(/(?<!\r)\n/g) || []).length;
  let text = original.replace(/\r\n/g, '\n');
  // Already applied? (check this first, because some replacements contain the original text)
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

// ---------- AppStateContext: no demo addresses
const S = 'components/AppStateContext.tsx';
edit(S, "import { addresses as seedAddresses, type Address } from '@/lib/mockData';",
        "import type { Address } from '@/lib/mockData';", 'state: import');
edit(S, "const MAX_RECENT = 8;\n",
`const MAX_RECENT = 8;

// Sample addresses that older versions put on every new browser.
const OLD_DEMO_ADDRESS_IDS = ['addr-001', 'addr-002', 'addr-003'];

// Shown while the customer has not added an address yet.
const NO_ADDRESS: Address = {
  id: 'none',
  label: 'Delivery address',
  line: 'Add your delivery address',
  area: '',
  note: '',
  isDefault: false,
};
`, 'state: constants');
edit(S, "  selectedAddress: Address;\n  selectAddress:", "  selectedAddress: Address;\n  hasAddress: boolean;\n  selectAddress:", 'state: type');
edit(S, "useState<Address[]>(seedAddresses);", "useState<Address[]>([]);", 'state: start with no addresses');
edit(S, "useState<string>(seedAddresses[0].id);", "useState<string>('');", 'state: start with nothing selected');
edit(S,
`    if (savedAddresses?.addresses?.length) {
      setAddresses(savedAddresses.addresses);
      const validId = savedAddresses.addresses.some((a) => a.id === savedAddresses.selectedId);
      setSelectedAddressId(validId ? (savedAddresses.selectedId as string) : savedAddresses.addresses[0].id);
    }`,
`    // Drop the old sample addresses, keep only addresses the customer added.
    const realAddresses = (savedAddresses?.addresses ?? []).filter((a) => !OLD_DEMO_ADDRESS_IDS.includes(a.id));
    if (realAddresses.length) {
      setAddresses(realAddresses);
      const validId = realAddresses.some((a) => a.id === savedAddresses?.selectedId);
      setSelectedAddressId(validId ? (savedAddresses?.selectedId as string) : realAddresses[0].id);
    }`, 'state: remove old sample addresses');
edit(S, "addresses.find((a) => a.id === selectedAddressId) ?? addresses[0],",
        "addresses.find((a) => a.id === selectedAddressId) ?? addresses[0] ?? NO_ADDRESS,", 'state: fallback when none');
edit(S, "    () => ({\n      addresses,\n      selectedAddress,",
        "    () => ({\n      addresses,\n      hasAddress: addresses.length > 0,\n      selectedAddress,", 'state: hasAddress');

// ---------- Home page address bar
const B = 'app/components/AddressSearchBar.tsx';
edit(B, "const { addresses, selectedAddress, selectAddress, searchQuery, setSearchQuery } = useAppState();",
        "const { addresses, hasAddress, selectedAddress, selectAddress, searchQuery, setSearchQuery } = useAppState();", 'bar: hasAddress');
edit(B, "const areaLabel = selectedAddress.area.split(',')[0];",
        "const areaLabel = selectedAddress.area.split(',')[0] || 'your area';", 'bar: area text');
edit(B, "Deliver to · {selectedAddress.label}</span>",
        "{hasAddress ? `Deliver to · ${selectedAddress.label}` : 'Delivery address'}</span>", 'bar: label');
edit(B, "placeholder=\"Search restaurants, dishes or cuisines — try “smash burger” or “halwa puri”\"",
        "placeholder=\"Search restaurants, dishes or cuisines\"", 'bar: search hint');

// ---------- Restaurants heading
edit('app/components/DiscoveryBoard.tsx', "const areaLabel = selectedAddress.area.split(',')[0];",
     "const areaLabel = selectedAddress.area.split(',')[0] || 'your area';", 'discovery: area text');

// ---------- Top bar pill
edit('components/Topbar.tsx', "const { selectedAddress } = useAppState();",
     "const { selectedAddress, hasAddress } = useAppState();", 'topbar: hasAddress');
edit('components/Topbar.tsx', "              Delivering to {areaLabel}\n",
     "              {hasAddress ? `Delivering to ${areaLabel}` : 'Add delivery address'}\n", 'topbar: pill text');

// ---------- Checkout
const C = 'app/cart-and-checkout/components/CheckoutFlow.tsx';
edit(C, "const { selectedAddress } = useAppState();", "const { selectedAddress, hasAddress } = useAppState();", 'checkout: hasAddress');
edit(C, "const outOfZone = !venue || !venue.zones.some((z) => selectedAddress.area.toLowerCase().startsWith(z.toLowerCase()));",
        "const outOfZone =\n    hasAddress && (!venue || !venue.zones.some((z) => selectedAddress.area.toLowerCase().startsWith(z.toLowerCase())));", 'checkout: zone check');
edit(C, "lines.length > 0 && !!venue && !belowMinimum && !outOfZone",
        "lines.length > 0 && !!venue && hasAddress && !belowMinimum && !outOfZone", 'checkout: address required');
edit(C, "          outOfZone={outOfZone}\n          paymentUnavailable=",
        "          outOfZone={outOfZone}\n          noAddress={!hasAddress}\n          paymentUnavailable=", 'checkout: pass noAddress');
const O = 'app/cart-and-checkout/components/OrderSummary.tsx';
edit(O, "  outOfZone: boolean;\n  paymentUnavailable: boolean;", "  outOfZone: boolean;\n  noAddress?: boolean;\n  paymentUnavailable: boolean;", 'summary: prop type');
edit(O, "  outOfZone,\n  paymentUnavailable,\n  paymentLabel,\n  canPlace,\n  onPlace,\n}: OrderSummaryProps)",
        "  outOfZone,\n  noAddress = false,\n  paymentUnavailable,\n  paymentLabel,\n  canPlace,\n  onPlace,\n}: OrderSummaryProps)", 'summary: prop');
edit(O, "    : outOfZone\n      ? 'Choose an address inside the delivery zone'",
        "    : noAddress\n      ? 'Add a delivery address to continue'\n      : outOfZone\n      ? 'Choose an address inside the delivery zone'", 'summary: message');

// ---------- Address list in checkout
const P = 'app/cart-and-checkout/components/AddressPicker.tsx';
edit(P, "const { addresses, selectedAddress, selectAddress } = useAppState();",
        "const { addresses, hasAddress, selectedAddress, selectAddress } = useAppState();", 'picker: hasAddress');
edit(P, "      {outOfZone ? (\n",
`      {!hasAddress ? (
        <div className="fade-in mt-4 flex items-start gap-3 rounded-xl bg-muted p-4 text-sm">
          <MapPin size={18} className="mt-0.5 shrink-0 text-primary" />
          <div>
            <p className="font-bold">No delivery address yet</p>
            <p className="mt-0.5 text-xs text-muted-foreground">
              Tap “Add new” above and enter where we should deliver your order.
            </p>
          </div>
        </div>
      ) : outOfZone ? (
`, 'picker: empty message');

// ---------- Add-address form text
edit('components/AddAddressModal.tsx', "placeholder=\"e.g. Gulberg III, Lahore\"", "placeholder=\"Start typing your area\"", 'form: area hint');
edit('components/AddAddressModal.tsx', "placeholder=\"Home, Office, Ammi's house…\"", "placeholder=\"Home, Office…\"", 'form: name hint');

// ---------- Page description
edit('app/layout.tsx', "DirectBite connects Lahore diners with verified restaurants", "DirectBite connects you with verified local restaurants", 'layout: description');

console.log(`\nDone. changed ${done}, already done ${skipped}, problems ${failed}.`);
