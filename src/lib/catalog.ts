// Loads everything customers browse (restaurants, menus, deals, coupons, payment
// methods) from your Supabase database and converts it to the shapes the screens use.

import { supabase } from '@/lib/supabase';
import type {
  Category,
  Coupon,
  Dish,
  MenuCategory,
  MenuItem,
  Offer,
  PaymentMethod,
  Restaurant,
} from '@/lib/mockData';
import type { RestaurantMenu } from '@/lib/menus';

/** Shown when a restaurant or dish has no photo. */
export const NO_IMAGE = '/assets/images/no_image.png';

export interface CatalogCoupon extends Coupon {
  /** null = works at every restaurant */
  restaurantId: string | null;
}

export interface Catalog {
  categories: Category[];
  restaurants: Restaurant[];
  popularDishes: Dish[];
  coupons: CatalogCoupon[];
  paymentMethods: PaymentMethod[];
  menus: Record<string, RestaurantMenu>;
}

// eslint-disable-next-line @typescript-eslint/no-explicit-any
type Row = Record<string, any>;

function rows(res: { data: unknown; error: { message: string } | null }, what: string): Row[] {
  if (res.error) throw new Error(`Could not load ${what}: ${res.error.message}`);
  return (res.data ?? []) as Row[];
}

function toRestaurant(r: Row): Restaurant {
  return {
    id: r.id,
    name: r.name,
    slug: r.slug,
    cuisines: r.cuisines ?? [],
    rating: Number(r.rating ?? 0),
    reviewCount: r.review_count ?? 0,
    etaMin: r.eta_min,
    etaMax: r.eta_max,
    deliveryFee: r.delivery_fee ?? 0,
    minOrder: r.min_order ?? 0,
    status: r.status,
    verified: Boolean(r.verified),
    image: r.image || NO_IMAGE,
    alt: r.alt || r.name,
    offer: r.offer ?? undefined,
    priceTier: r.price_tier as Restaurant['priceTier'],
    zones: r.zones ?? [],
    closesAt: r.closes_at,
    opensAt: r.opens_at ?? undefined,
  };
}

function toItem(r: Row): MenuItem {
  const modifiers = Array.isArray(r.modifiers) ? r.modifiers : [];
  return {
    id: r.id,
    categoryId: r.category_id,
    name: r.name,
    description: r.description ?? '',
    price: r.price,
    promoPrice: r.promo_price ?? undefined,
    image: r.image ?? '',
    alt: r.alt || r.name,
    dietary: r.dietary ?? [],
    allergens: r.allergens ?? [],
    spice: r.spice ?? undefined,
    stock: r.stock ?? 'in',
    stockLeft: r.stock_left ?? undefined,
    modifiers: modifiers.length > 0 ? modifiers : undefined,
    popular: r.popular ? true : undefined,
    serves: r.serves ?? undefined,
  };
}

function toOffer(r: Row): Offer {
  return {
    id: r.id,
    title: r.title,
    description: r.description ?? '',
    code: r.code ?? undefined,
    minSpend: r.min_spend ?? undefined,
    expiresIn: r.expires_in ?? '',
    tone: r.tone ?? 'primary',
  };
}

export async function loadCatalog(): Promise<Catalog> {
  const [cats, rests, mcats, mitems, offs, coups, pays] = await Promise.all([
    supabase.from('categories').select('*').order('sort_order'),
    supabase.from('restaurants').select('*').order('priority', { ascending: false }).order('created_at').order('sort_order'),
    supabase.from('menu_categories').select('*').order('sort_order'),
    supabase.from('menu_items').select('*').order('sort_order'),
    supabase.from('offers').select('*').order('priority', { ascending: false }).order('sort_order'),
    supabase.from('coupons').select('*'),
    supabase.from('payment_methods').select('*').order('sort_order'),
  ]);

  const restaurants = rows(rests, 'restaurants').map(toRestaurant);

  const menus: Record<string, RestaurantMenu> = {};
  for (const r of restaurants) {
    menus[r.id] = { categories: [], items: [], offers: [], searchHint: 'Search the menu…' };
  }
  for (const c of rows(mcats, 'menu categories')) {
    const category: MenuCategory = { id: c.id, label: c.label };
    menus[c.restaurant_id]?.categories.push(category);
  }
  for (const i of rows(mitems, 'dishes')) {
    menus[i.restaurant_id]?.items.push(toItem(i));
  }
  for (const o of rows(offs, 'offers')) {
    if (o.restaurant_id) menus[o.restaurant_id]?.offers.push(toOffer(o));
  }
  for (const menu of Object.values(menus)) {
    const names = menu.categories.slice(0, 3).map((c) => c.label.toLowerCase());
    if (names.length > 0) menu.searchHint = `Search ${names.join(', ')}…`;
  }

  // Popular dishes = the dishes restaurant owners marked "Popular dish" in the owner app.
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

  return {
    categories: rows(cats, 'categories').map((c) => ({
      id: c.id,
      label: c.label,
      emoji: c.emoji ?? '',
      count: 0, // the home page counts these itself
    })),
    restaurants,
    popularDishes,
    coupons: rows(coups, 'coupons')
      .filter((c) => c.active !== false)
      .map((c) => ({
        code: c.code,
        kind: c.kind,
        value: c.value,
        maxDiscount: c.max_discount ?? undefined,
        minSpend: c.min_spend ?? 0,
        description: c.description ?? '',
        restaurantId: c.restaurant_id ?? null,
      })),
    paymentMethods: rows(pays, 'payment methods').map((p) => ({
      id: p.id,
      type: p.type,
      label: p.label,
      detail: p.detail ?? '',
      available: Boolean(p.available),
      unavailableReason: p.unavailable_reason ?? undefined,
    })),
    menus,
  };
}
