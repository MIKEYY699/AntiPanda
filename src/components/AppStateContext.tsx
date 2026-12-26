'use client';

import React, { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import type { Address } from '@/lib/mockData';

const FAVORITES_KEY = 'directbite.favorites.v1';
const RECENT_KEY = 'directbite.recent.v1';
const ADDRESSES_KEY = 'directbite.addresses.v1';
const MAX_RECENT = 8;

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

interface AppStateValue {
  addresses: Address[];
  selectedAddress: Address;
  hasAddress: boolean;
  selectAddress: (id: string) => void;
  addAddress: (input: Omit<Address, 'id' | 'isDefault'>) => Address;
  updateAddress: (id: string, input: Omit<Address, 'id' | 'isDefault'>) => void;
  removeAddress: (id: string) => void;
  setDefaultAddress: (id: string) => void;
  favorites: string[];
  isFavorite: (restaurantId: string) => boolean;
  toggleFavorite: (restaurantId: string) => void;
  recentlyViewed: string[];
  recordViewed: (restaurantId: string) => void;
  searchQuery: string;
  setSearchQuery: (query: string) => void;
}

const AppStateContext = createContext<AppStateValue | null>(null);

function readJson<T>(key: string): T | null {
  try {
    const raw = window.localStorage.getItem(key);
    return raw ? (JSON.parse(raw) as T) : null;
  } catch {
    return null;
  }
}

function writeJson(key: string, value: unknown): void {
  try {
    window.localStorage.setItem(key, JSON.stringify(value));
  } catch {
    // Storage blocked or full: the session still works, it just is not remembered.
  }
}

export function AppStateProvider({ children }: { children: React.ReactNode }) {
  const [addresses, setAddresses] = useState<Address[]>([]);
  const [selectedAddressId, setSelectedAddressId] = useState<string>('');
  const [favorites, setFavorites] = useState<string[]>([]);
  const [recentlyViewed, setRecentlyViewed] = useState<string[]>([]);
  const [searchQuery, setSearchQuery] = useState('');
  const [hydrated, setHydrated] = useState(false);

  // Read saved preferences once, after the first render, so server and browser HTML match.
  useEffect(() => {
    const savedAddresses = readJson<{ addresses?: Address[]; selectedId?: string }>(ADDRESSES_KEY);
    // Drop the old sample addresses, keep only addresses the customer added.
    const realAddresses = (savedAddresses?.addresses ?? []).filter((a) => !OLD_DEMO_ADDRESS_IDS.includes(a.id));
    if (realAddresses.length) {
      setAddresses(realAddresses);
      const validId = realAddresses.some((a) => a.id === savedAddresses?.selectedId);
      setSelectedAddressId(validId ? (savedAddresses?.selectedId as string) : realAddresses[0].id);
    }

    const savedFavorites = readJson<string[]>(FAVORITES_KEY);
    if (Array.isArray(savedFavorites)) setFavorites(savedFavorites.filter((id) => typeof id === 'string'));

    const savedRecent = readJson<string[]>(RECENT_KEY);
    if (Array.isArray(savedRecent)) setRecentlyViewed(savedRecent.filter((id) => typeof id === 'string').slice(0, MAX_RECENT));

    setHydrated(true);
  }, []);

  useEffect(() => {
    if (!hydrated) return;
    writeJson(ADDRESSES_KEY, { addresses, selectedId: selectedAddressId });
  }, [addresses, selectedAddressId, hydrated]);

  useEffect(() => {
    if (!hydrated) return;
    writeJson(FAVORITES_KEY, favorites);
  }, [favorites, hydrated]);

  useEffect(() => {
    if (!hydrated) return;
    writeJson(RECENT_KEY, recentlyViewed);
  }, [recentlyViewed, hydrated]);

  const selectedAddress = useMemo(
    () => addresses.find((a) => a.id === selectedAddressId) ?? addresses[0] ?? NO_ADDRESS,
    [addresses, selectedAddressId]
  );

  const selectAddress = useCallback((id: string) => {
    setSelectedAddressId(id);
  }, []);

  const addAddress = useCallback((input: Omit<Address, 'id' | 'isDefault'>): Address => {
    const address: Address = {
      ...input,
      id: `addr-${Date.now().toString(36)}-${Math.random().toString(36).slice(2, 6)}`,
      isDefault: addresses.length === 0,
    };
    setAddresses((prev) => [...prev, address]);
    setSelectedAddressId(address.id);
    return address;
  }, [addresses.length]);

  const updateAddress = useCallback((id: string, input: Omit<Address, 'id' | 'isDefault'>) => {
    setAddresses((prev) => prev.map((address) =>
      address.id === id ? { ...address, ...input } : address
    ));
  }, []);

  const removeAddress = useCallback((id: string) => {
    setAddresses((prev) => {
      const remaining = prev.filter((address) => address.id !== id);
      const removed = prev.find((address) => address.id === id);
      const next = removed?.isDefault && remaining.length > 0
        ? remaining.map((address, index) => ({ ...address, isDefault: index === 0 }))
        : remaining;
      if (selectedAddressId === id) {
        const fallback = next.find((address) => address.isDefault) ?? next[0];
        setSelectedAddressId(fallback?.id ?? '');
      }
      return next;
    });
  }, [selectedAddressId]);

  const setDefaultAddress = useCallback((id: string) => {
    setAddresses((prev) => prev.map((address) => ({
      ...address,
      isDefault: address.id === id,
    })));
    setSelectedAddressId(id);
  }, []);

  const isFavorite = useCallback((restaurantId: string) => favorites.includes(restaurantId), [favorites]);

  const toggleFavorite = useCallback((restaurantId: string) => {
    setFavorites((prev) =>
      prev.includes(restaurantId) ? prev.filter((id) => id !== restaurantId) : [...prev, restaurantId]
    );
  }, []);

  const recordViewed = useCallback((restaurantId: string) => {
    setRecentlyViewed((prev) => [restaurantId, ...prev.filter((id) => id !== restaurantId)].slice(0, MAX_RECENT));
  }, []);

  const value = useMemo<AppStateValue>(
    () => ({
      addresses,
      hasAddress: addresses.length > 0,
      selectedAddress,
      selectAddress,
      addAddress,
      updateAddress,
      removeAddress,
      setDefaultAddress,
      favorites,
      isFavorite,
      toggleFavorite,
      recentlyViewed,
      recordViewed,
      searchQuery,
      setSearchQuery,
    }),
    [
      addresses,
      selectedAddress,
      selectAddress,
      addAddress,
      updateAddress,
      removeAddress,
      setDefaultAddress,
      favorites,
      isFavorite,
      toggleFavorite,
      recentlyViewed,
      recordViewed,
      searchQuery,
    ]
  );

  return <AppStateContext.Provider value={value}>{children}</AppStateContext.Provider>;
}

export function useAppState(): AppStateValue {
  const ctx = useContext(AppStateContext);
  if (!ctx) {
    throw new Error('useAppState must be used within an AppStateProvider');
  }
  return ctx;
}
