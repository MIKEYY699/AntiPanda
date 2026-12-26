'use client';

import React, { useMemo, useState } from 'react';
import { SearchX } from 'lucide-react';
import { useCatalog } from '@/components/CatalogContext';
import { useAppState } from '@/components/AppStateContext';
import CategoryChips from '@/app/components/CategoryChips';
import RestaurantCard from '@/app/components/RestaurantCard';
import EmptyState from '@/components/ui/EmptyState';

// Maps a home-page category chip to the cuisine label used by the restaurants.
const categoryCuisine: Record<string, string> = {
  bbq: 'BBQ & Grill',
  desi: 'Desi',
  biryani: 'Biryani',
  burgers: 'Burgers',
  pizza: 'Pizza',
  chinese: 'Chinese',
  dessert: 'Desserts',
  breakfast: 'Breakfast',
};

export default function DiscoveryBoard() {
  const { selectedAddress, isFavorite, toggleFavorite, searchQuery, setSearchQuery } = useAppState();
  const { categories, restaurants, getMenu } = useCatalog();
  const [activeCategory, setActiveCategory] = useState('all');

  // Real counts computed from the restaurant list instead of hard-coded numbers.
  const categoriesWithCounts = useMemo(
    () =>
      categories.map((category) => {
        const cuisine = categoryCuisine[category.id];
        const count =
          category.id === 'all'
            ? restaurants.length
            : restaurants.filter((r) => r.cuisines.some((c) => c.toLowerCase() === cuisine?.toLowerCase())).length;
        return { ...category, count };
      }),
    [categories, restaurants]
  );

  // One searchable string per restaurant, including every dish on its menu.
  const searchIndex = useMemo(() => {
    const index = new Map<string, string>();
    restaurants.forEach((r) => {
      const menu = getMenu(r.id);
      const haystack = [
        r.name,
        r.cuisines.join(' '),
        r.offer ?? '',
        ...(menu?.items.map((item) => `${item.name} ${item.description}`) ?? []),
      ]
        .join(' ')
        .toLowerCase();
      index.set(r.id, haystack);
    });
    return index;
  }, [restaurants, getMenu]);

  const query = searchQuery.trim().toLowerCase();
  const areaLabel = selectedAddress.area.split(',')[0] || 'your area';

  const visible = useMemo(() => {
    const cuisine = categoryCuisine[activeCategory];
    let list = restaurants.filter((r) => {
      if (cuisine && !r.cuisines.some((c) => c.toLowerCase() === cuisine.toLowerCase())) return false;
      if (query && !(searchIndex.get(r.id) ?? '').includes(query)) return false;
      return true;
    });
    return list;
  }, [activeCategory, query, searchIndex, restaurants]);

  const acceptingCount = visible.filter((r) => r.status !== 'closed').length;

  const clearAll = () => {
    setActiveCategory('all');
    setSearchQuery('');
  };

  return (
    <section aria-label="Restaurants near you" className="space-y-5">
      <CategoryChips
        items={categoriesWithCounts}
        activeId={activeCategory}
        onSelect={setActiveCategory}
      />

      <div className="flex items-end justify-between">
        <div>
          <h2 className="text-xl font-bold">
            {searchQuery.trim() ? `Search results for “${searchQuery.trim()}”` : `Restaurants delivering to ${areaLabel}`}
          </h2>
          <p className="text-sm text-muted-foreground">
            <span className="tabular">{visible.length}</span> found ·{' '}
            <span className="tabular">{acceptingCount}</span> accepting orders now
          </p>
        </div>
      </div>

      {visible.length === 0 ? (
        <EmptyState
          icon={<SearchX size={26} />}
          title="No restaurants found"
          description={
            query
              ? 'No restaurant or dish matches that search yet. Try a dish name, a cuisine or a restaurant name.'
              : 'Try switching cuisine — some restaurants only deliver to certain areas.'
          }
          actionLabel={query ? 'Clear search' : 'Clear category'}
          onAction={clearAll}
        />
      ) : (
        <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 xl:grid-cols-4">
          {visible.map((r) => (
            <RestaurantCard
              key={r.id}
              restaurant={r}
              isFavorite={isFavorite(r.id)}
              onToggleFavorite={toggleFavorite}
            />
          ))}
        </div>
      )}
    </section>
  );
}
