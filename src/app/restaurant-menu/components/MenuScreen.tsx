'use client';

import React, { useEffect } from 'react';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { Store } from 'lucide-react';
import { useCatalog } from '@/components/CatalogContext';
import { useAppState } from '@/components/AppStateContext';
import EmptyState from '@/components/ui/EmptyState';
import RestaurantHeader from '@/app/restaurant-menu/components/RestaurantHeader';
import OffersRow from '@/app/restaurant-menu/components/OffersRow';
import MenuBoard from '@/app/restaurant-menu/components/MenuBoard';

// Reads ?r=<restaurant-slug> from the link and shows THAT restaurant's menu.
export default function MenuScreen() {
  const params = useSearchParams();
  const { restaurants, getMenu } = useCatalog();
  const slug = params.get('r');
  const restaurant = restaurants.find((r) => r.slug === slug);
  const menu = restaurant ? getMenu(restaurant.id) : null;
  const { recordViewed } = useAppState();
  const restaurantId = restaurant?.id;

  // Remember the restaurant for the "Recently viewed" row on the home page.
  useEffect(() => {
    if (restaurantId) recordViewed(restaurantId);
  }, [restaurantId, recordViewed]);

  if (!restaurant || !menu) {
    return (
      <div className="mx-auto max-w-xl py-10">
        <EmptyState
          icon={<Store size={26} />}
          title="Choose a restaurant first"
          description="Pick a restaurant from the home page and its menu will open here."
          actionLabel="Browse restaurants"
          actionHref="/"
        />
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <RestaurantHeader restaurant={restaurant} />
      <OffersRow offers={menu.offers} />
      <MenuBoard
        key={restaurant.id}
        restaurant={restaurant}
        categories={menu.categories}
        items={menu.items}
        searchHint={menu.searchHint}
      />
    </div>
  );
}
