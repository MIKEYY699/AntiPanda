'use client';

import React, { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';

export interface CartLine {
  lineId: string;
  itemId: string;
  name: string;
  image: string;
  alt: string;
  basePrice: number;
  modifiers: {id: string;label: string;price: number;}[];
  instructions: string;
  quantity: number;
}

interface CartRestaurant {
  id: string;
  name: string;
  slug: string;
}

interface CartContextValue {
  restaurant: CartRestaurant | null;
  lines: CartLine[];
  addLine: (restaurant: CartRestaurant, line: Omit<CartLine, 'lineId'>) => 'added' | 'conflict';
  forceReplace: (restaurant: CartRestaurant, line: Omit<CartLine, 'lineId'>) => void;
  updateQuantity: (lineId: string, quantity: number) => void;
  removeLine: (lineId: string) => void;
  updateInstructions: (lineId: string, instructions: string) => void;
  clearCart: () => void;
  itemCount: number;
  subtotal: number;
  lineTotal: (line: CartLine) => number;
}

const CartContext = createContext<CartContextValue | null>(null);

// The cart is saved in the browser so it survives a refresh or closing the tab.
// Backend integration (later): also save it per logged-in user.
const CART_STORAGE_KEY = 'antipanda.cart.v1';

let lineCounter = 0;
function nextLineId(): string {
  lineCounter += 1;
  // Time-based prefix keeps ids unique even after a cart is restored from storage.
  return `line-${Date.now().toString(36)}-${lineCounter}`;
}

export function CartProvider({ children }: {children: React.ReactNode;}) {
  const [restaurant, setRestaurant] = useState<CartRestaurant | null>(null);
  const [lines, setLines] = useState<CartLine[]>([]);
  const [hydrated, setHydrated] = useState(false);

  // Load the saved cart once, after the first render (keeps server and browser HTML identical).
  useEffect(() => {
    try {
      const raw = window.localStorage.getItem(CART_STORAGE_KEY);
      if (raw) {
        const saved = JSON.parse(raw);
        if (saved && Array.isArray(saved.lines) && saved.lines.length > 0 && saved.restaurant) {
          setRestaurant(saved.restaurant);
          setLines(saved.lines);
        }
      }
    } catch {
      // Corrupt or blocked storage: just start with an empty cart.
    }
    setHydrated(true);
  }, []);

  // Save every change (only after the saved cart has been loaded, so we never overwrite it with an empty one).
  useEffect(() => {
    if (!hydrated) return;
    try {
      window.localStorage.setItem(CART_STORAGE_KEY, JSON.stringify({ restaurant, lines }));
    } catch {
      // Storage full or blocked: the cart still works, it just will not be remembered.
    }
  }, [restaurant, lines, hydrated]);

  const lineTotal = useCallback((line: CartLine) => {
    const modTotal = line.modifiers.reduce((sum, m) => sum + m.price, 0);
    return (line.basePrice + modTotal) * line.quantity;
  }, []);

  const mergeOrAppend = useCallback((existing: CartLine[], incoming: Omit<CartLine, 'lineId'>): CartLine[] => {
    const signature = (l: {itemId: string;modifiers: {id: string;}[];instructions: string;}) =>
    `${l.itemId}|${l.modifiers.
    map((m) => m.id).
    sort().
    join(',')}|${l.instructions}`;
    const target = signature(incoming);
    const match = existing.find((l) => signature(l) === target);
    if (match) {
      return existing.map((l) =>
      l.lineId === match.lineId ? { ...l, quantity: l.quantity + incoming.quantity } : l
      );
    }
    return [...existing, { ...incoming, lineId: nextLineId() }];
  }, []);

  const addLine = useCallback(
    (rest: CartRestaurant, line: Omit<CartLine, 'lineId'>): 'added' | 'conflict' => {
      if (restaurant && restaurant.id !== rest.id && lines.length > 0) {
        return 'conflict';
      }
      setRestaurant(rest);
      setLines((prev) => mergeOrAppend(prev, line));
      return 'added';
    },
    [restaurant, lines.length, mergeOrAppend]
  );

  const forceReplace = useCallback((rest: CartRestaurant, line: Omit<CartLine, 'lineId'>) => {
    setRestaurant(rest);
    setLines([{ ...line, lineId: nextLineId() }]);
  }, []);

  const updateQuantity = useCallback((lineId: string, quantity: number) => {
    setLines((prev) =>
    quantity <= 0 ?
    prev.filter((l) => l.lineId !== lineId) :
    prev.map((l) => l.lineId === lineId ? { ...l, quantity } : l)
    );
  }, []);

  const removeLine = useCallback((lineId: string) => {
    setLines((prev) => prev.filter((l) => l.lineId !== lineId));
  }, []);

  const updateInstructions = useCallback((lineId: string, instructions: string) => {
    setLines((prev) => prev.map((l) => l.lineId === lineId ? { ...l, instructions } : l));
  }, []);

  const clearCart = useCallback(() => {
    setLines([]);
    setRestaurant(null);
  }, []);

  const itemCount = useMemo(() => lines.reduce((sum, l) => sum + l.quantity, 0), [lines]);
  const subtotal = useMemo(() => lines.reduce((sum, l) => sum + lineTotal(l), 0), [lines, lineTotal]);

  const value = useMemo<CartContextValue>(
    () => ({
      restaurant,
      lines,
      addLine,
      forceReplace,
      updateQuantity,
      removeLine,
      updateInstructions,
      clearCart,
      itemCount,
      subtotal,
      lineTotal
    }),
    [restaurant, lines, addLine, forceReplace, updateQuantity, removeLine, updateInstructions, clearCart, itemCount, subtotal, lineTotal]
  );

  return <CartContext.Provider value={value}>{children}</CartContext.Provider>;
}

export function useCart(): CartContextValue {
  const ctx = useContext(CartContext);
  if (!ctx) {
    throw new Error('useCart must be used within a CartProvider');
  }
  return ctx;
}