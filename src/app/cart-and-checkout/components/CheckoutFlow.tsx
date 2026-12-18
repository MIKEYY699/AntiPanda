'use client';

import React, { useMemo, useRef, useState } from 'react';
import Link from 'next/link';
import { ChevronLeft, ShoppingBag, Utensils } from 'lucide-react';
import { useCart } from '@/components/CartContext';
import { useAppState } from '@/components/AppStateContext';
import { restaurants, coupons, paymentMethods, type Coupon } from '@/lib/mockData';
import EmptyState from '@/components/ui/EmptyState';
import Toast from '@/components/ui/Toast';
import CartLines from '@/app/cart-and-checkout/components/CartLines';
import CouponBox from '@/app/cart-and-checkout/components/CouponBox';
import AddressPicker from '@/app/cart-and-checkout/components/AddressPicker';
import PaymentPicker from '@/app/cart-and-checkout/components/PaymentPicker';
import OrderSummary from '@/app/cart-and-checkout/components/OrderSummary';
import OrderPlaced from '@/app/cart-and-checkout/components/OrderPlaced';

const TAX_RATE = 0.16;
const SERVICE_FEE = 35;
const ORDERS_KEY = 'directbite.orders.v1';

export default function CheckoutFlow() {
  const { lines, restaurant, subtotal, clearCart, itemCount, lineTotal } = useCart();
  const { selectedAddress } = useAppState();
  // The restaurant that owns the items in the cart (falls back to the first one only while the cart is empty).
  const venue = restaurants.find((r) => r.id === restaurant?.id) ?? restaurants[0];
  const [appliedCoupon, setAppliedCoupon] = useState<Coupon | null>(null);
  const [paymentId, setPaymentId] = useState(paymentMethods[0].id);
  const [placedOrder, setPlacedOrder] = useState<{ ref: string; total: number; payment: string; address: string } | null>(null);
  const [toast, setToast] = useState<{ message: string; tone: 'success' | 'warning' } | null>(null);
  // Guard against duplicate submissions even if the button is hit twice in the same tick.
  const submitLock = useRef(false);

  const selectedPayment = paymentMethods.find((p) => p.id === paymentId) ?? paymentMethods[0];

  const totals = useMemo(() => {
    let discount = 0;
    if (appliedCoupon && subtotal >= appliedCoupon.minSpend) {
      discount =
        appliedCoupon.kind === 'fixed'
          ? appliedCoupon.value
          : Math.min(Math.round((subtotal * appliedCoupon.value) / 100), appliedCoupon.maxDiscount ?? Infinity);
    }
    discount = Math.min(discount, subtotal);
    const delivery = venue.deliveryFee;
    const taxable = subtotal - discount;
    const tax = Math.round(taxable * TAX_RATE);
    const total = Math.max(0, taxable + delivery + tax + SERVICE_FEE);
    return { discount, delivery, tax, serviceFee: SERVICE_FEE, total };
  }, [appliedCoupon, subtotal, venue.deliveryFee]);

  // Zones are listed as area names, so compare against the start of the full address.
  const outOfZone = !venue.zones.some((z) => selectedAddress.area.toLowerCase().startsWith(z.toLowerCase()));
  const belowMinimum = subtotal < venue.minOrder;
  const canPlace = lines.length > 0 && !belowMinimum && !outOfZone && selectedPayment.available;

  const handlePlaceOrder = () => {
    if (submitLock.current || !canPlace) return;
    submitLock.current = true;

    const ref = `DB-${Date.now().toString().slice(-6)}`;
    const address = `${selectedAddress.line}, ${selectedAddress.area}`;

    // Save the order locally so the reference and totals survive a refresh. A real
    // backend order call is still required before this becomes a live order.
    try {
      const raw = window.localStorage.getItem(ORDERS_KEY);
      const existing = raw ? JSON.parse(raw) : [];
      const orders = Array.isArray(existing) ? existing : [];
      orders.unshift({
        reference: ref,
        placedAt: new Date().toISOString(),
        restaurant: venue.name,
        items: lines.map((line) => ({
          name: line.name,
          quantity: line.quantity,
          instructions: line.instructions,
          modifiers: line.modifiers.map((m) => m.label),
          total: lineTotal(line),
        })),
        subtotal,
        discount: totals.discount,
        delivery: totals.delivery,
        tax: totals.tax,
        serviceFee: totals.serviceFee,
        total: totals.total,
        payment: selectedPayment.label,
        address,
      });
      window.localStorage.setItem(ORDERS_KEY, JSON.stringify(orders.slice(0, 20)));
    } catch {
      // Storage blocked: the order still completes in this session.
    }

    setPlacedOrder({
      ref,
      total: totals.total,
      payment: selectedPayment.label,
      address,
    });
    clearCart();
    submitLock.current = false;
  };

  if (placedOrder) {
    return (
      <OrderPlaced
        reference={placedOrder.ref}
        total={placedOrder.total}
        paymentLabel={placedOrder.payment}
        address={placedOrder.address}
        restaurantName={venue.name}
        etaMin={venue.etaMin}
        etaMax={venue.etaMax}
      />
    );
  }

  if (lines.length === 0) {
    return (
      <div className="mx-auto max-w-xl py-10">
        <EmptyState
          icon={<ShoppingBag size={26} />}
          title="Your cart is empty"
          description="Pick a dish from a restaurant menu and it will show up here with its exact price, discount and delivery fee."
          actionLabel="Browse restaurants"
          actionHref="/"
        />
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-3 sm:flex-row sm:items-end sm:justify-between">
        <div>
          <Link
            href={`/restaurant-menu?r=${venue.slug}`}
            className="mb-2 inline-flex items-center gap-1 text-xs font-bold text-muted-foreground transition-colors hover:text-primary"
          >
            <ChevronLeft size={14} />
            Back to menu
          </Link>
          <h1 className="text-2xl font-bold tracking-tight md:text-3xl">Checkout</h1>
          <p className="mt-1 flex items-center gap-1.5 text-sm text-muted-foreground">
            <Utensils size={14} className="text-primary" />
            <span className="tabular">{itemCount}</span> items from <span className="font-bold text-foreground">{restaurant?.name}</span>
          </p>
        </div>
        <p className="rounded-full bg-accent/10 px-4 py-2 text-xs font-bold text-accent">
          Your total is recalculated from the cart before you place the order
        </p>
      </div>

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-[1fr_380px] xl:grid-cols-[1fr_420px]">
        <div className="min-w-0 space-y-6">
          <CartLines />
          <AddressPicker
            outOfZone={outOfZone}
            restaurantName={venue.name}
            zones={venue.zones}
          />
          <PaymentPicker selectedId={paymentId} onSelect={setPaymentId} />
          <CouponBox
            coupons={coupons}
            subtotal={subtotal}
            applied={appliedCoupon}
            onApply={(c) => {
              setAppliedCoupon(c);
              setToast({ message: `Coupon ${c.code} applied`, tone: 'success' });
            }}
            onRemove={() => setAppliedCoupon(null)}
          />
        </div>

        <OrderSummary
          subtotal={subtotal}
          discount={totals.discount}
          delivery={totals.delivery}
          tax={totals.tax}
          serviceFee={totals.serviceFee}
          total={totals.total}
          couponCode={appliedCoupon?.code ?? null}
          minOrder={venue.minOrder}
          belowMinimum={belowMinimum}
          outOfZone={outOfZone}
          paymentUnavailable={!selectedPayment.available}
          paymentLabel={selectedPayment.label}
          canPlace={canPlace}
          onPlace={handlePlaceOrder}
        />
      </div>

      <Toast message={toast?.message ?? null} tone={toast?.tone} onDismiss={() => setToast(null)} />
    </div>
  );
}
