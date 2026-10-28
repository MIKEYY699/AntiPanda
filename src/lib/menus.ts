// Per-restaurant menus. Every restaurant in mockData.ts gets its own categories,
// dishes and offers, so opening a restaurant shows ITS menu (not one shared menu).
//
// Backend integration (later): replace getMenu() with a fetch such as
//   GET /restaurants/:id/menu
// The return shape stays the same, so no screen needs to change.
//
// Photos: items without a photo simply show as text rows (many real restaurants
// do this). To add a photo, set `image` and `alt` on the item.

import {
  menuCategories as smashCategories,
  menuItems as smashItems,
  offers as smashOffers,
  type MenuCategory,
  type MenuItem,
  type ModifierGroup,
  type Offer,
} from '@/lib/mockData';

export interface RestaurantMenu {
  categories: MenuCategory[];
  items: MenuItem[];
  offers: Offer[];
  searchHint: string;
}

// ---------- helpers ----------
function dish(
  id: string,
  categoryId: string,
  name: string,
  description: string,
  price: number,
  extra: Partial<MenuItem> = {}
): MenuItem {
  return {
    id,
    categoryId,
    name,
    description,
    price,
    image: '',
    alt: name,
    dietary: [],
    allergens: [],
    stock: 'in',
    ...extra,
  };
}

const VEG = ['Vegetarian'];

const karahiSize: ModifierGroup = {
  id: 'mod-karahi-size',
  label: 'Choose size',
  required: true,
  multiple: false,
  options: [
    { id: 'karahi-half', label: 'Half (2 people)', price: 0 },
    { id: 'karahi-full', label: 'Full (4 people)', price: 1500 },
  ],
};

const pizzaSize: ModifierGroup = {
  id: 'mod-pizza-size',
  label: 'Choose size',
  required: true,
  multiple: false,
  options: [
    { id: 'pz-small', label: 'Small 8"', price: 0 },
    { id: 'pz-medium', label: 'Medium 10"', price: 450 },
    { id: 'pz-large', label: 'Large 14"', price: 900 },
  ],
};

const pizzaExtras: ModifierGroup = {
  id: 'mod-pizza-extras',
  label: 'Add extras',
  required: false,
  multiple: true,
  options: [
    { id: 'pz-cheese', label: 'Extra mozzarella', price: 150 },
    { id: 'pz-olives', label: 'Black olives', price: 80 },
    { id: 'pz-jalapeno', label: 'Jalapeños', price: 60 },
  ],
};

const spiceLevel: ModifierGroup = {
  id: 'mod-spice',
  label: 'Spice level',
  required: false,
  multiple: false,
  options: [
    { id: 'spice-mild', label: 'Mild', price: 0 },
    { id: 'spice-medium', label: 'Medium', price: 0 },
    { id: 'spice-hot', label: 'Extra hot', price: 0 },
  ],
};

const chowSize: ModifierGroup = {
  id: 'mod-portion',
  label: 'Portion',
  required: true,
  multiple: false,
  options: [
    { id: 'portion-regular', label: 'Regular (1 person)', price: 0 },
    { id: 'portion-large', label: 'Large (2 people)', price: 380 },
  ],
};

const offer = (
  id: string,
  title: string,
  description: string,
  expiresIn: string,
  tone: Offer['tone'],
  extra: Partial<Offer> = {}
): Offer => ({ id, title, description, expiresIn, tone, ...extra });

// Shared platform offers that match the coupons available at checkout.
const platformOffers = (prefix: string): Offer[] => [
  offer(`${prefix}-bite10`, '10% off, up to Rs 250', 'Use code BITE10 on orders above Rs 1,000.', 'Ends Sunday', 'accent', {
    code: 'BITE10',
    minSpend: 1000,
  }),
  offer(`${prefix}-welcome`, 'Rs 150 off your first order', 'Use code WELCOME150 on orders above Rs 700.', 'New customers', 'warning', {
    code: 'WELCOME150',
    minSpend: 700,
  }),
];

// ---------- Bundu Khan Gulberg (rest-001) ----------
const bunduKhan: RestaurantMenu = {
  searchHint: 'Search tikka, karahi, naan…',
  categories: [
    { id: 'bk-bbq', label: 'BBQ & Platters' },
    { id: 'bk-karahi', label: 'Karahi & Curries' },
    { id: 'bk-bread', label: 'Naan & Rice' },
    { id: 'bk-drinks', label: 'Drinks' },
    { id: 'bk-sweet', label: 'Desserts' },
  ],
  items: [
    dish('bk-001', 'bk-bbq', 'Chicken Tikka (Leg)', 'Charcoal-grilled leg piece marinated overnight in yogurt and tikka masala. Served with mint chutney.', 520, { popular: true, spice: 2, allergens: ['Dairy'] }),
    dish('bk-002', 'bk-bbq', 'Chicken Tikka (Chest)', 'Juicy chest piece with the same house marinade, grilled over charcoal.', 560, { spice: 2, allergens: ['Dairy'] }),
    dish('bk-003', 'bk-bbq', 'Beef Seekh Kabab (4 pc)', 'Hand-minced beef with green chilli and fresh coriander, cooked on skewers.', 780, { popular: true, spice: 2 }),
    dish('bk-004', 'bk-bbq', 'Chicken Malai Boti', 'Creamy boneless chicken cubes, mild and tender. Great for kids.', 980, { allergens: ['Dairy'] }),
    dish('bk-005', 'bk-bbq', 'Reshmi Kabab (4 pc)', 'Silky chicken mince kababs with cream and cashew paste.', 850, { allergens: ['Dairy', 'Nuts'] }),
    dish('bk-006', 'bk-bbq', 'Mutton Chops (6 pc)', 'Tender lamb chops marinated in raw papaya and spices.', 2450, { spice: 2, stock: 'low', stockLeft: 5 }),
    dish('bk-007', 'bk-bbq', 'Bundu Khan BBQ Platter', 'Tikka, seekh kabab, malai boti and reshmi kabab with 2 naan, raita and salad.', 2650, { popular: true, serves: 'Serves 2', allergens: ['Dairy', 'Gluten'] }),
    dish('bk-008', 'bk-karahi', 'Chicken Karahi', 'Cooked in its own juices with tomatoes, ginger and green chilli. Priced for a half portion.', 1850, { spice: 2, modifiers: [karahiSize, spiceLevel] }),
    dish('bk-009', 'bk-karahi', 'Mutton Karahi', 'Slow-cooked mutton on the bone with black pepper. Priced for a half portion.', 3100, { spice: 2, modifiers: [karahiSize, spiceLevel] }),
    dish('bk-010', 'bk-karahi', 'Daal Mash Tarka', 'Creamy white lentils finished with garlic and butter tarka.', 480, { dietary: VEG, allergens: ['Dairy'] }),
    dish('bk-011', 'bk-bread', 'Plain Naan', 'Fresh from the tandoor.', 60, { dietary: VEG, allergens: ['Gluten'] }),
    dish('bk-012', 'bk-bread', 'Roghni Naan', 'Soft naan brushed with ghee and topped with sesame.', 90, { dietary: VEG, allergens: ['Gluten', 'Dairy'] }),
    dish('bk-013', 'bk-bread', 'Chicken Pulao', 'Fragrant yakhni pulao with tender chicken and fried onions.', 520, { allergens: [] }),
    dish('bk-014', 'bk-bread', 'Raita', 'Cool yogurt with cucumber and roasted cumin.', 120, { dietary: VEG, allergens: ['Dairy'] }),
    dish('bk-015', 'bk-drinks', 'Sweet Lassi', 'Thick, chilled and topped with malai.', 250, { dietary: VEG, allergens: ['Dairy'] }),
    dish('bk-016', 'bk-drinks', 'Soft Drink (345 ml)', 'Cola, lemon-lime or orange.', 120, { dietary: VEG }),
    dish('bk-017', 'bk-drinks', 'Mineral Water (500 ml)', '', 80, { dietary: VEG }),
    dish('bk-018', 'bk-sweet', 'Kheer', 'Slow-cooked rice pudding with cardamom and pistachios.', 260, { dietary: VEG, allergens: ['Dairy', 'Nuts'] }),
    dish('bk-019', 'bk-sweet', 'Gulab Jamun (2 pc)', 'Warm syrup-soaked dumplings.', 220, { dietary: VEG, allergens: ['Dairy', 'Gluten'], stock: 'out' }),
  ],
  offers: [
    offer('bk-offer-1', '20% off BBQ platters', 'Auto-applied on BBQ platters. Minimum order Rs 800, maximum saving Rs 600.', 'Ends Sunday', 'primary', { minSpend: 800 }),
    ...platformOffers('bk'),
  ],
};

// ---------- Biryani Bazaar (rest-002) ----------
const biryaniBazaar: RestaurantMenu = {
  searchHint: 'Search biryani, raita, kabab…',
  categories: [
    { id: 'bb-biryani', label: 'Biryani' },
    { id: 'bb-sides', label: 'Sides & Starters' },
    { id: 'bb-drinks', label: 'Drinks' },
    { id: 'bb-sweet', label: 'Desserts' },
  ],
  items: [
    dish('bb-001', 'bb-biryani', 'Chicken Dum Biryani', 'Layered basmati and spiced chicken, sealed and slow-cooked. Comes with raita.', 520, { popular: true, spice: 2, allergens: ['Dairy'], modifiers: [chowSize] }),
    dish('bb-002', 'bb-biryani', 'Beef Biryani', 'Tender beef pieces in a rich, aromatic masala. Comes with raita.', 620, { spice: 2, allergens: ['Dairy'], modifiers: [chowSize] }),
    dish('bb-003', 'bb-biryani', 'Mutton Biryani', 'Slow-cooked mutton on the bone. Comes with raita.', 880, { spice: 2, allergens: ['Dairy'] }),
    dish('bb-004', 'bb-biryani', 'Sindhi Biryani', 'Tangy and fiery with potatoes, plums and green chillies.', 580, { popular: true, spice: 3 }),
    dish('bb-005', 'bb-biryani', 'Aloo Biryani', 'Spiced potatoes layered with fragrant rice.', 380, { dietary: VEG, spice: 1 }),
    dish('bb-006', 'bb-biryani', 'Family Biryani Pack', 'Four plates of chicken biryani with raita and salad.', 1990, { serves: 'Serves 4', allergens: ['Dairy'], promoPrice: 1790 }),
    dish('bb-007', 'bb-sides', 'Shami Kabab (2 pc)', 'Pan-fried lentil and beef patties.', 240, { spice: 1, allergens: ['Eggs'] }),
    dish('bb-008', 'bb-sides', 'Chicken Chapli Kabab', 'Crisp-edged spiced patty with pomegranate seeds.', 320, { spice: 2 }),
    dish('bb-009', 'bb-sides', 'Extra Raita', '', 100, { dietary: VEG, allergens: ['Dairy'] }),
    dish('bb-010', 'bb-sides', 'Kachumber Salad', 'Cucumber, onion and tomato with lemon.', 120, { dietary: VEG }),
    dish('bb-011', 'bb-drinks', 'Soft Drink (345 ml)', '', 120, { dietary: VEG }),
    dish('bb-012', 'bb-drinks', 'Mint Margarita', 'Fresh mint, lemon and soda.', 220, { dietary: VEG }),
    dish('bb-013', 'bb-sweet', 'Zarda', 'Sweet saffron rice with dry fruits.', 240, { dietary: VEG, allergens: ['Nuts'] }),
    dish('bb-014', 'bb-sweet', 'Kheer', '', 200, { dietary: VEG, allergens: ['Dairy', 'Nuts'] }),
  ],
  offers: [
    offer('bb-offer-1', 'Free raita on 2 biryanis', 'Order two biryanis and get an extra raita free.', 'Ends in 3 days', 'primary'),
    ...platformOffers('bb'),
  ],
};

// ---------- Smash House Burgers (rest-003) — existing menu ----------
const smashHouse: RestaurantMenu = {
  searchHint: 'Search burgers, fries, shakes…',
  categories: smashCategories,
  items: smashItems,
  offers: smashOffers,
};

// ---------- Fire & Dough Pizzeria (rest-004) ----------
const fireAndDough: RestaurantMenu = {
  searchHint: 'Search pizza, pasta, wings…',
  categories: [
    { id: 'fd-pizza', label: 'Pizzas' },
    { id: 'fd-pasta', label: 'Pasta' },
    { id: 'fd-sides', label: 'Sides' },
    { id: 'fd-drinks', label: 'Drinks' },
    { id: 'fd-sweet', label: 'Desserts' },
  ],
  items: [
    dish('fd-001', 'fd-pizza', 'Margherita', 'Tomato sauce, fresh mozzarella and basil on a hand-stretched base. Priced for a small.', 850, { dietary: VEG, allergens: ['Gluten', 'Dairy'], modifiers: [pizzaSize, pizzaExtras] }),
    dish('fd-002', 'fd-pizza', 'Pepperoni Feast', 'Beef pepperoni, mozzarella and oregano. Priced for a small.', 1150, { popular: true, allergens: ['Gluten', 'Dairy'], modifiers: [pizzaSize, pizzaExtras] }),
    dish('fd-003', 'fd-pizza', 'Chicken Tikka Pizza', 'Tikka chicken, onions, green chillies and mozzarella. Priced for a small.', 1100, { popular: true, spice: 2, allergens: ['Gluten', 'Dairy'], modifiers: [pizzaSize, pizzaExtras] }),
    dish('fd-004', 'fd-pizza', 'Fajita Pizza', 'Peppers, onions, olives and marinated chicken. Priced for a small.', 1100, { spice: 1, allergens: ['Gluten', 'Dairy'], modifiers: [pizzaSize, pizzaExtras] }),
    dish('fd-005', 'fd-pizza', 'Veggie Garden', 'Mushrooms, capsicum, sweetcorn, olives and onions. Priced for a small.', 950, { dietary: VEG, allergens: ['Gluten', 'Dairy'], modifiers: [pizzaSize, pizzaExtras] }),
    dish('fd-006', 'fd-pasta', 'Creamy Chicken Alfredo', 'Fettuccine in garlic parmesan cream sauce with grilled chicken.', 1150, { allergens: ['Gluten', 'Dairy'] }),
    dish('fd-007', 'fd-pasta', 'Penne Arrabbiata', 'Spicy tomato and garlic sauce with basil.', 950, { dietary: VEG, spice: 2, allergens: ['Gluten'] }),
    dish('fd-008', 'fd-pasta', 'Lasagna', 'Baked beef lasagna with béchamel and melted cheese.', 1250, { allergens: ['Gluten', 'Dairy', 'Eggs'] }),
    dish('fd-009', 'fd-sides', 'Garlic Bread with Cheese', 'Toasted bread with garlic butter and mozzarella.', 450, { dietary: VEG, allergens: ['Gluten', 'Dairy'] }),
    dish('fd-010', 'fd-sides', 'Crispy Wings (8 pc)', 'Hot, BBQ or honey glaze with a ranch dip.', 780, { spice: 2, allergens: ['Dairy'] }),
    dish('fd-011', 'fd-drinks', 'Soft Drink (345 ml)', '', 120, { dietary: VEG }),
    dish('fd-012', 'fd-drinks', 'Soft Drink (1.5 L)', '', 290, { dietary: VEG }),
    dish('fd-013', 'fd-sweet', 'Nutella Calzone', 'Warm folded dough filled with Nutella.', 690, { dietary: VEG, allergens: ['Gluten', 'Nuts', 'Dairy'] }),
  ],
  offers: [
    offer('fd-offer-1', 'Free garlic bread with large pizzas', 'Order any large pizza and get garlic bread free.', 'Ends in 2 days', 'primary'),
    ...platformOffers('fd'),
  ],
};

// ---------- Wok This Way (rest-005) ----------
const wokThisWay: RestaurantMenu = {
  searchHint: 'Search chowmein, rice, soup…',
  categories: [
    { id: 'wk-mains', label: 'Mains' },
    { id: 'wk-rice', label: 'Rice & Noodles' },
    { id: 'wk-starters', label: 'Soups & Starters' },
    { id: 'wk-drinks', label: 'Drinks' },
  ],
  items: [
    dish('wk-001', 'wk-mains', 'Chicken Manchurian', 'Crispy chicken in a tangy garlic-soy sauce.', 980, { popular: true, spice: 1, allergens: ['Soy', 'Gluten'] }),
    dish('wk-002', 'wk-mains', 'Chicken Shashlik', 'Wok-fried chicken with peppers and pineapple in a sweet-sour glaze.', 1050, { allergens: ['Soy'] }),
    dish('wk-003', 'wk-mains', 'Beef with Black Pepper', 'Sliced beef stir-fried with crushed black pepper.', 1250, { spice: 2, allergens: ['Soy'] }),
    dish('wk-004', 'wk-mains', 'Vegetable Manchurian', 'Veg dumplings in a garlicky Manchurian sauce.', 780, { dietary: VEG, allergens: ['Soy', 'Gluten'] }),
    dish('wk-005', 'wk-rice', 'Chicken Chow Mein', 'Wok-tossed noodles with chicken and vegetables.', 720, { popular: true, allergens: ['Gluten', 'Soy', 'Eggs'], modifiers: [chowSize] }),
    dish('wk-006', 'wk-rice', 'Egg Fried Rice', 'Classic fried rice with egg and spring onion.', 580, { allergens: ['Eggs', 'Soy'], modifiers: [chowSize] }),
    dish('wk-007', 'wk-rice', 'Vegetable Chow Mein', '', 620, { dietary: VEG, allergens: ['Gluten', 'Soy'], modifiers: [chowSize] }),
    dish('wk-008', 'wk-starters', 'Hot & Sour Soup (bowl)', 'Peppery, tangy and loaded with chicken and egg.', 380, { spice: 2, allergens: ['Eggs', 'Soy'] }),
    dish('wk-009', 'wk-starters', 'Chicken Spring Rolls (4 pc)', 'Golden crispy rolls with chilli sauce.', 450, { allergens: ['Gluten'] }),
    dish('wk-010', 'wk-starters', 'Dynamite Prawns', 'Crispy prawns tossed in a spicy mayo.', 1450, { spice: 2, allergens: ['Shellfish', 'Eggs'], stock: 'low', stockLeft: 4 }),
    dish('wk-011', 'wk-drinks', 'Soft Drink (345 ml)', '', 120, { dietary: VEG }),
    dish('wk-012', 'wk-drinks', 'Green Tea', 'Hot jasmine tea.', 150, { dietary: VEG }),
  ],
  offers: platformOffers('wk'),
};

// ---------- Nashta Nagar (rest-006) — breakfast, closed in the evening ----------
const nashtaNagar: RestaurantMenu = {
  searchHint: 'Search halwa puri, paratha, chai…',
  categories: [
    { id: 'nn-sets', label: 'Nashta Sets' },
    { id: 'nn-paratha', label: 'Paratha & Eggs' },
    { id: 'nn-drinks', label: 'Chai & Lassi' },
  ],
  items: [
    dish('nn-001', 'nn-sets', 'Halwa Puri Nashta Set', '2 puri, chana, aloo bhujia, halwa and pickle.', 450, { popular: true, dietary: VEG, allergens: ['Gluten', 'Dairy'] }),
    dish('nn-002', 'nn-sets', 'Siri Paye Set', 'Slow-cooked trotters with 2 naan. Weekends only.', 780, { spice: 3, allergens: ['Gluten'], stock: 'low', stockLeft: 6 }),
    dish('nn-003', 'nn-sets', 'Chana Puri (2 pc)', '', 280, { dietary: VEG, allergens: ['Gluten'] }),
    dish('nn-004', 'nn-paratha', 'Aloo Paratha', 'Stuffed with spiced potato, served with butter and achar.', 220, { popular: true, dietary: VEG, allergens: ['Gluten', 'Dairy'] }),
    dish('nn-005', 'nn-paratha', 'Anda Paratha', 'Paratha with fried egg inside.', 260, { allergens: ['Gluten', 'Eggs'] }),
    dish('nn-006', 'nn-paratha', 'Omelette (2 eggs)', 'With green chilli and onions.', 180, { allergens: ['Eggs'] }),
    dish('nn-007', 'nn-drinks', 'Doodh Patti Chai', 'Strong, creamy, slow-brewed.', 120, { dietary: VEG, allergens: ['Dairy'] }),
    dish('nn-008', 'nn-drinks', 'Sweet Lassi', '', 220, { dietary: VEG, allergens: ['Dairy'] }),
  ],
  offers: [
    offer('nn-offer-1', 'Free chai with nashta sets', 'One free doodh patti with every Halwa Puri set.', 'Mornings only', 'primary'),
  ],
};

// ---------- Sweet Tooth Atelier (rest-007) ----------
const sweetTooth: RestaurantMenu = {
  searchHint: 'Search brownie, cake, shakes…',
  categories: [
    { id: 'st-cakes', label: 'Cakes & Slices' },
    { id: 'st-brownies', label: 'Brownies & Cookies' },
    { id: 'st-shakes', label: 'Shakes & Ice Cream' },
  ],
  items: [
    dish('st-001', 'st-cakes', 'Triple Chocolate Slice', 'Three layers of chocolate sponge and ganache.', 520, { popular: true, dietary: VEG, allergens: ['Gluten', 'Dairy', 'Eggs'] }),
    dish('st-002', 'st-cakes', 'Red Velvet Slice', 'Cream-cheese frosting on a velvet sponge.', 540, { dietary: VEG, allergens: ['Gluten', 'Dairy', 'Eggs'] }),
    dish('st-003', 'st-cakes', 'Lotus Biscoff Cheesecake Slice', 'Baked cheesecake over a biscoff base.', 620, { dietary: VEG, allergens: ['Gluten', 'Dairy', 'Eggs'] }),
    dish('st-004', 'st-cakes', 'Chocolate Fudge Cake (1 lb)', 'Whole cake, made to order. Feeds 6–8.', 2800, { dietary: VEG, serves: 'Serves 6–8', allergens: ['Gluten', 'Dairy', 'Eggs'] }),
    dish('st-005', 'st-brownies', 'Molten Lava Brownie', 'Warm brownie with a gooey chocolate centre.', 450, { popular: true, dietary: VEG, allergens: ['Gluten', 'Dairy', 'Eggs'] }),
    dish('st-006', 'st-brownies', 'Brownie Box (6 pc)', 'Fudgy brownies, assorted toppings.', 1350, { dietary: VEG, allergens: ['Gluten', 'Dairy', 'Eggs', 'Nuts'] }),
    dish('st-007', 'st-brownies', 'Chocolate Chip Cookies (4 pc)', '', 480, { dietary: VEG, allergens: ['Gluten', 'Dairy', 'Eggs'] }),
    dish('st-008', 'st-shakes', 'Oreo Shake', 'Thick milkshake blended with Oreo cookies.', 540, { dietary: VEG, allergens: ['Gluten', 'Dairy'] }),
    dish('st-009', 'st-shakes', 'Mango Ice Cream Tub (500 ml)', 'Made with Sindhri mangoes.', 750, { dietary: VEG, allergens: ['Dairy'] }),
  ],
  offers: [
    offer('st-offer-1', 'Free brownie on orders over Rs 2,000', 'A Molten Lava Brownie is added free. Automatically applied.', 'Ends Sunday', 'primary', { minSpend: 2000 }),
    ...platformOffers('st'),
  ],
};

// ---------- Haveli Karahi Point (rest-008) ----------
const haveli: RestaurantMenu = {
  searchHint: 'Search karahi, handi, naan…',
  categories: [
    { id: 'hv-combo', label: 'Family Deals' },
    { id: 'hv-karahi', label: 'Karahi & Handi' },
    { id: 'hv-bbq', label: 'BBQ' },
    { id: 'hv-bread', label: 'Naan & Sides' },
    { id: 'hv-drinks', label: 'Drinks' },
  ],
  items: [
    dish('hv-001', 'hv-combo', 'Family Karahi + 4 Naan', 'Full chicken karahi with 4 naan, raita and salad. Limited daily batch.', 3450, { promoPrice: 2799, popular: true, serves: 'Serves 4', stock: 'low', stockLeft: 3, spice: 2, allergens: ['Gluten', 'Dairy'] }),
    dish('hv-002', 'hv-karahi', 'Chicken Karahi', 'Desi ghee, tomato and ginger. Priced for a half portion.', 1750, { spice: 2, popular: true, modifiers: [karahiSize, spiceLevel] }),
    dish('hv-003', 'hv-karahi', 'Namkeen Gosht', 'Mutton in a light salt-and-pepper broth. Priced for a half portion.', 3200, { spice: 1, modifiers: [karahiSize] }),
    dish('hv-004', 'hv-karahi', 'Chicken Handi', 'Creamy handi with fresh cream and green chillies.', 1650, { spice: 1, allergens: ['Dairy'], modifiers: [karahiSize] }),
    dish('hv-005', 'hv-bbq', 'Chicken Tikka (2 pc)', '', 700, { spice: 2, allergens: ['Dairy'] }),
    dish('hv-006', 'hv-bbq', 'Seekh Kabab (4 pc)', '', 750, { spice: 2 }),
    dish('hv-007', 'hv-bread', 'Tandoori Naan', '', 55, { dietary: VEG, allergens: ['Gluten'] }),
    dish('hv-008', 'hv-bread', 'Garlic Naan', '', 100, { dietary: VEG, allergens: ['Gluten', 'Dairy'] }),
    dish('hv-009', 'hv-bread', 'Raita', '', 100, { dietary: VEG, allergens: ['Dairy'] }),
    dish('hv-010', 'hv-drinks', 'Soft Drink (345 ml)', '', 120, { dietary: VEG }),
    dish('hv-011', 'hv-drinks', 'Doodh Soda', 'Chilled milk with soda and sugar.', 180, { dietary: VEG, allergens: ['Dairy'] }),
  ],
  offers: platformOffers('hv'),
};

const menus: Record<string, RestaurantMenu> = {
  'rest-001': bunduKhan,
  'rest-002': biryaniBazaar,
  'rest-003': smashHouse,
  'rest-004': fireAndDough,
  'rest-005': wokThisWay,
  'rest-006': nashtaNagar,
  'rest-007': sweetTooth,
  'rest-008': haveli,
};

export function getMenu(restaurantId: string): RestaurantMenu | null {
  return menus[restaurantId] ?? null;
}
