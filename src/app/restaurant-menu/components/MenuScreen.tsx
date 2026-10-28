'use client';

import React from 'react';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { Store } from 'lucide-react';
import { restaurants } from '@/lib/mockData';
import { getMenu } from '@/lib/menus';
import EmptyState from '@/components/ui/EmptyState';
import RestaurantHeader from '@/app/restaurant-menu/components/RestaurantHeader';
import OffersRow from '@/app/restaurant-menu/components/OffersRow';
import MenuBoard from '@/app/restaurant-menu/components/MenuBoard';

// Reads ?r=<restaurant-slug> from the link and shows THAT restaurant's menu.
export default function MenuScreen() {
  const params = useSearchParams();
  const slug = params.get('r');
  const restaurant = restaurants.find((r) => r.slug === slug);
  const menu = restaurant ? getMenu(restaurant.id) : null;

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
