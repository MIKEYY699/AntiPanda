// Sends a real order to your database (the owner app receives it instantly).

import { supabase } from '@/lib/supabase';

export interface PlaceOrderItem {
  menuItemId: string;
  name: string;
  quantity: number;
  instructions: string;
  modifiers: { id: string; label: string; price: number }[];
  lineTotal: number;
}

export interface PlaceOrderInput {
  restaurantId: string;
  customerName: string;
  customerPhone: string;
  paymentMethod: string;
  deliveryAddress: string;
  couponCode: string | null;
  subtotal: number;
  discount: number;
  deliveryFee: number;
  tax: number;
  serviceFee: number;
  total: number;
  items: PlaceOrderItem[];
}

// Customers do not need an account: each browser gets a private "guest" account,
// so an order is always linked to the person who placed it.
async function ensureGuestSession(): Promise<void> {
  const { data } = await supabase.auth.getSession();
  if (data.session) return;
  const { error } = await supabase.auth.signInAnonymously();
  if (error) {
    if (/anonymous/i.test(error.message)) {
      throw new Error(
        'Guest checkout is not switched on yet. In Supabase, open Authentication settings and turn on "Allow anonymous sign-ins".'
      );
    }
    throw new Error(error.message);
  }
}

function newReference(): string {
  const bytes = new Uint32Array(1);
  crypto.getRandomValues(bytes);
  return `DB-${10_000_000 + (bytes[0] % 90_000_000)}`;
}

export async function placeOrder(input: PlaceOrderInput): Promise<{ reference: string; orderId: string }> {
  await ensureGuestSession();

  for (let attempt = 0; attempt < 3; attempt++) {
    const reference = newReference();
    const { data, error } = await supabase.rpc('place_order', {
      p_restaurant_id: input.restaurantId,
      p_reference: reference,
      p_customer_name: input.customerName,
      p_customer_phone: input.customerPhone,
      p_payment_method: input.paymentMethod,
      p_delivery_address: input.deliveryAddress,
      p_coupon_code: input.couponCode ?? '',
      p_subtotal: input.subtotal,
      p_discount: input.discount,
      p_delivery_fee: input.deliveryFee,
      p_tax: input.tax,
      p_service_fee: input.serviceFee,
      p_total: input.total,
      p_items: input.items.map((i) => ({
        menu_item_id: i.menuItemId,
        name: i.name,
        quantity: i.quantity,
        instructions: i.instructions,
        modifiers: i.modifiers,
        line_total: i.lineTotal,
      })),
    });
    if (!error) return { reference, orderId: String(data) };
    // 23505 = that reference number already exists (very rare): try a new one.
    if (error.code === '23505') continue;
    if (error.code === 'PGRST202') {
      throw new Error('Ordering is not set up yet. Run customer_orders_migration.sql in the Supabase SQL Editor.');
    }
    throw new Error(error.message);
  }
  throw new Error('Could not create an order number. Please try again.');
}
