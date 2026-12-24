'use client';

import React, { useEffect, useMemo, useRef, useState } from 'react';
import Link from 'next/link';
import { ChevronLeft, ShoppingBag, Utensils } from 'lucide-react';
import { useCart } from '@/components/CartContext';
import { useAppState } from '@/components/AppStateContext';
import { type Coupon } from '@/lib/mockData';
import { useCatalog } from '@/components/CatalogContext';
import { newOrderReference, placeOrder } from '@/lib/orders';
import EmptyState from '@/components/ui/EmptyState';
import Toast from '@/components/ui/Toast';
import CartLines from '@/app/cart-and-checkout/components/CartLines';
import CouponBox from '@/app/cart-and-checkout/components/CouponBox';
import ContactBox, {
  isContactValid,
  type ContactDetails,
} from '@/app/cart-and-checkout/components/ContactBox';
import AddressPicker from '@/app/cart-and-checkout/components/AddressPicker';
import PaymentPicker from '@/app/cart-and-checkout/components/PaymentPicker';
import OrderSummary from '@/app/cart-and-checkout/components/OrderSummary';
import OrderPlaced from '@/app/cart-and-checkout/components/OrderPlaced';

const TAX_RATE = 0.16;
const SERVICE_FEE = 35;
const CONTACT_KEY = 'directbite.contact.v1';

export default function CheckoutFlow() {
  const { lines, restaurant, subtotal, clearCart, itemCount, lineTotal } = useCart();
  const { selectedAddress, hasAddress } = useAppState();
  const { restaurants, coupons: allCoupons, paymentMethods, reload: reloadCatalog } = useCatalog();
  // The restaurant that owns the items in the cart.
  const venue = restaurants.find((r) => r.id === restaurant?.id);
  // Codes that work everywhere plus the codes created by this restaurant.
  const coupons = useMemo(
    () => allCoupons.filter((c) => !c.restaurantId || c.restaurantId === venue?.id),
    [allCoupons, venue?.id]
  );
  const [appliedCoupon, setAppliedCoupon] = useState<Coupon | null>(null);
  const [paymentId, setPaymentId] = useState(paymentMethods[0]?.id ?? '');
  const [contact, setContact] = useState<ContactDetails>({ name: '', phone: '' });
  const [placing, setPlacing] = useState(false);
  const [placedOrder, setPlacedOrder] = useState<{
    orderId: string;
    ref: string;
    total: number;
    payment: string;
    address: string;
    venueName: string;
    etaMin: number;
    etaMax: number;
  } | null>(null);
  const [toast, setToast] = useState<{ message: string; tone: 'success' | 'warning' } | null>(null);
  // Guard against duplicate submissions even if the button is hit twice in the same tick.
  const submitLock = useRef(false);
  const pendingReference = useRef<string | null>(null);

  const selectedPayment = paymentMethods.find((p) => p.id === paymentId) ?? paymentMethods[0];

  // Remember the customer's name and phone on this device for next time.
  useEffect(() => {
    try {
      const raw = window.localStorage.getItem(CONTACT_KEY);
      if (!raw) return;
      const saved = JSON.parse(raw);
      setContact({ name: String(saved?.name ?? ''), phone: String(saved?.phone ?? '') });
    } catch {
      // Storage blocked or corrupt: the customer just types them again.
    }
  }, []);

  // The restaurant in the cart was removed from the app after the dishes were added.
  const venueGone = lines.length > 0 && !venue;
  useEffect(() => {
    if (venueGone) clearCart();
  }, [venueGone, clearCart]);

  const totals = useMemo(() => {
    let discount = 0;
    if (appliedCoupon && subtotal >= appliedCoupon.minSpend) {
      discount =
        appliedCoupon.kind === 'fixed'
          ? appliedCoupon.value
          : Math.min(
              Math.round((subtotal * appliedCoupon.value) / 100),
              appliedCoupon.maxDiscount ?? Infinity
            );
    }
    discount = Math.min(discount, subtotal);
    const delivery = venue?.deliveryFee ?? 0;
    const taxable = subtotal - discount;
    const tax = Math.round(taxable * TAX_RATE);
    const total = Math.max(0, taxable + delivery + tax + SERVICE_FEE);
    return { discount, delivery, tax, serviceFee: SERVICE_FEE, total };
  }, [appliedCoupon, subtotal, venue?.deliveryFee]);

  // Zones are listed as area names, so compare against the start of the full address.
  const outOfZone =
    !venue ||
    !venue.zones.some((z) => selectedAddress.area.toLowerCase().startsWith(z.toLowerCase()));
  const belowMinimum = subtotal < (venue?.minOrder ?? 0);
  const contactValid = isContactValid(contact);
  const canPlace =
    lines.length > 0 &&
    !!venue &&
    !belowMinimum &&
    !outOfZone &&
    !!selectedPayment?.available &&
    contactValid &&
    !placing;

  const handlePlaceOrder = async () => {
    if (submitLock.current || !canPlace || !venue) return;
    submitLock.current = true;
    setPlacing(true);

    const address = `${selectedAddress.line}, ${selectedAddress.area}`;
    const reference = pendingReference.current ?? newOrderReference();
    pendingReference.current = reference;

    try {
      // Saved in your database: the restaurant sees it in the owner app straight away.
      const { reference: orderReference, orderId } = await placeOrder(
        {
          restaurantId: venue.id,
          customerName: contact.name.trim(),
          customerPhone: contact.phone.trim(),
          paymentMethod: selectedPayment.label,
          deliveryAddress: address,
          couponCode: appliedCoupon?.code ?? null,
          subtotal,
          discount: totals.discount,
          deliveryFee: totals.delivery,
          tax: totals.tax,
          serviceFee: totals.serviceFee,
          total: totals.total,
          items: lines.map((line) => ({
            menuItemId: line.itemId,
            name: line.name,
            quantity: line.quantity,
            instructions: line.instructions,
            modifiers: line.modifiers,
            lineTotal: lineTotal(line),
          })),
        },
        reference
      );
      try {
        window.localStorage.setItem(
          CONTACT_KEY,
          JSON.stringify({ name: contact.name.trim(), phone: contact.phone.trim() })
        );
      } catch {
        // Storage blocked: they will just type their details next time.
      }

      setPlacedOrder({
        orderId,
        ref: orderReference,
        total: totals.total,
        payment: selectedPayment.label,
        address,
        venueName: venue.name,
        etaMin: venue.etaMin,
        etaMax: venue.etaMax,
      });
      clearCart();
      pendingReference.current = null;
    } catch (e) {
      // Keep the reference so an uncertain result can be retried without a duplicate.
      setToast({
        message:
          e instanceof Error ? e.message : 'We could not place your order. Please try again.',
        tone: 'warning',
      });
      reloadCatalog();
    } finally {
      submitLock.current = false;
      setPlacing(false);
    }
  };

  if (placedOrder) {
    return (
      <OrderPlaced
        orderId={placedOrder.orderId}
        reference={placedOrder.ref}
        total={placedOrder.total}
        paymentLabel={placedOrder.payment}
        address={placedOrder.address}
        restaurantName={placedOrder.venueName}
        etaMin={placedOrder.etaMin}
        etaMax={placedOrder.etaMax}
      />
    );
  }

  if (venueGone) {
    return (
      <div className="mx-auto max-w-xl py-10">
        <EmptyState
          icon={<ShoppingBag size={26} />}
          title="This restaurant is no longer available"
          description="The restaurant in your cart has been removed, so the cart was cleared. Pick another restaurant to continue."
          actionLabel="Browse restaurants"
          actionHref="/"
        />
      </div>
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

  if (!venue) return null;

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
            <span className="tabular">{itemCount}</span> items from{' '}
            <span className="font-bold text-foreground">{restaurant?.name}</span>
          </p>
        </div>
        <p className="rounded-full bg-accent/10 px-4 py-2 text-xs font-bold text-accent">
          Your total is recalculated from the cart before you place the order
        </p>
      </div>

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-[1fr_380px] xl:grid-cols-[1fr_420px]">
        <div className="min-w-0 space-y-6">
          <CartLines />
          <AddressPicker outOfZone={outOfZone} restaurantName={venue.name} zones={venue.zones} />
          <ContactBox value={contact} onChange={setContact} />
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
          noAddress={!hasAddress}
          paymentUnavailable={!selectedPayment?.available}
          paymentLabel={selectedPayment?.label ?? ''}
          canPlace={canPlace}
          onPlace={handlePlaceOrder}
        />
      </div>

      <Toast message={toast?.message ?? null} tone={toast?.tone} onDismiss={() => setToast(null)} />
    </div>
  );
}
