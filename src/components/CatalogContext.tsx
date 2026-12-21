'use client';

import React, { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { RefreshCw, UtensilsCrossed } from 'lucide-react';
import { loadCatalog, type Catalog, type CatalogCoupon } from '@/lib/catalog';
import { isSupabaseConfigured, supabase } from '@/lib/supabase';
import type { Category, Dish, PaymentMethod, Restaurant } from '@/lib/mockData';
import type { RestaurantMenu } from '@/lib/menus';

interface CatalogContextValue {
  categories: Category[];
  restaurants: Restaurant[];
  popularDishes: Dish[];
  coupons: CatalogCoupon[];
  paymentMethods: PaymentMethod[];
  getMenu: (restaurantId: string) => RestaurantMenu | null;
  reload: () => Promise<void>;
}

const CatalogContext = createContext<CatalogContextValue | null>(null);

// Refresh quietly when the customer comes back to the tab, at most once a minute.
const REFRESH_AFTER_MS = 60_000;

export function CatalogProvider({ children }: { children: React.ReactNode }) {
  const [catalog, setCatalog] = useState<Catalog | null>(null);
  const [error, setError] = useState<string | null>(null);
  const lastLoaded = useRef(0);

  const reload = useCallback(async () => {
    if (!isSupabaseConfigured) {
      setError('The database address is missing. Check the .env.local file, then restart the app.');
      return;
    }
    try {
      const next = await loadCatalog();
      lastLoaded.current = Date.now();
      setCatalog(next);
      setError(null);
    } catch (e) {
      // Keep showing what we already have if a background refresh fails.
      setError(e instanceof Error ? e.message : 'Something went wrong while loading.');
    }
  }, []);

  useEffect(() => {
    reload();
  }, [reload]);

  // LIVE UPDATES: when an owner adds or edits a restaurant, a dish or an offer in the
  // owner app, the customer app reloads the catalog by itself (no refresh needed).
  useEffect(() => {
    if (!isSupabaseConfigured) return;
    let timer: ReturnType<typeof setTimeout> | undefined;
    const reloadSoon = () => {
      // Wait a moment so several quick changes cause only one reload.
      if (timer) clearTimeout(timer);
      timer = setTimeout(() => reload(), 800);
    };
    let channel = supabase.channel('catalog-live');
    for (const table of ['restaurants', 'menu_categories', 'menu_items', 'offers']) {
      channel = channel.on('postgres_changes', { event: '*', schema: 'public', table }, reloadSoon);
    }
    channel.subscribe();
    return () => {
      if (timer) clearTimeout(timer);
      supabase.removeChannel(channel);
    };
  }, [reload]);

  useEffect(() => {
    const onVisible = () => {
      if (document.visibilityState === 'visible' && Date.now() - lastLoaded.current > REFRESH_AFTER_MS) {
        reload();
      }
    };
    document.addEventListener('visibilitychange', onVisible);
    return () => document.removeEventListener('visibilitychange', onVisible);
  }, [reload]);

  const value = useMemo<CatalogContextValue | null>(() => {
    if (!catalog) return null;
    return {
      categories: catalog.categories,
      restaurants: catalog.restaurants,
      popularDishes: catalog.popularDishes,
      coupons: catalog.coupons,
      paymentMethods: catalog.paymentMethods,
      getMenu: (id: string) => catalog.menus[id] ?? null,
      reload,
    };
  }, [catalog, reload]);

  if (!value) {
    return (
      <div className="flex min-h-screen flex-col items-center justify-center gap-4 bg-background p-6 text-center">
        <span className="flex h-14 w-14 items-center justify-center rounded-2xl bg-primary text-primary-foreground">
          <UtensilsCrossed size={26} />
        </span>
        {error ? (
          <>
            <div>
              <p className="text-lg font-bold">We could not load the restaurants</p>
              <p className="mx-auto mt-1 max-w-md text-sm text-muted-foreground">{error}</p>
            </div>
            <button
              type="button"
              onClick={reload}
              className="inline-flex items-center gap-2 rounded-full bg-primary px-5 py-2.5 text-sm font-bold text-primary-foreground transition-all active:scale-95"
            >
              <RefreshCw size={15} />
              Try again
            </button>
          </>
        ) : (
          <p className="text-sm font-semibold text-muted-foreground">Loading restaurants…</p>
        )}
      </div>
    );
  }

  return <CatalogContext.Provider value={value}>{children}</CatalogContext.Provider>;
}

export function useCatalog(): CatalogContextValue {
  const ctx = useContext(CatalogContext);
  if (!ctx) throw new Error('useCatalog must be used inside <CatalogProvider>');
  return ctx;
}
