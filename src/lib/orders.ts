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

export function newOrderReference(): string {
  const bytes = new Uint32Array(1);
  crypto.getRandomValues(bytes);
  return `DB-${10_000_000 + (bytes[0] % 90_000_000)}`;
}

export async function cancelOrder(orderId: string): Promise<void> {
  const { error } = await supabase.rpc('cancel_customer_order', {
    p_order_id: orderId,
  });
  if (
    error?.code === 'PGRST202' ||
    (error?.code === '42703' && error.message.includes('customer_id'))
  ) {
    throw new Error(
      'Order cancellation is not fully configured on the server yet. Run the latest customer_order_cancellation_migration.sql in the Supabase SQL Editor, then try again.'
    );
  }
  if (error) throw new Error(error.message);
}

async function findOrderId(reference: string): Promise<string | null> {
  const { data, error } = await supabase
    .from('orders')
    .select('id')
    .eq('reference', reference)
    .maybeSingle();
  if (error) throw new Error(error.message);
  return data?.id == null ? null : String(data.id);
}

export async function placeOrder(
  input: PlaceOrderInput,
  reference = newOrderReference()
): Promise<{ reference: string; orderId: string }> {
  await ensureGuestSession();

  let result: Awaited<ReturnType<typeof supabase.rpc>>;
  try {
    result = await supabase.rpc('place_order', {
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
  } catch (error) {
    try {
      const orderId = await findOrderId(reference);
      if (orderId) return { reference, orderId };
    } catch (lookupError) {
      throw new Error(
        `We could not confirm whether your order was placed. Check My Orders before trying again. Reference: ${reference}. Request error: ${error instanceof Error ? error.message : String(error)}. Lookup error: ${lookupError instanceof Error ? lookupError.message : String(lookupError)}`
      );
    }
    throw new Error(
      `We could not confirm whether your order was placed. Check My Orders before trying again. Reference: ${reference}. Request error: ${error instanceof Error ? error.message : String(error)}`
    );
  }

  if (result.error) {
    if (result.error.code === 'PGRST202') {
      throw new Error(
        'Ordering is not set up yet. Run customer_orders_migration.sql in the Supabase SQL Editor.'
      );
    }
    const orderId = await findOrderId(reference);
    if (orderId) return { reference, orderId };
    throw new Error(result.error.message);
  }
  return { reference, orderId: String(result.data) };
}
