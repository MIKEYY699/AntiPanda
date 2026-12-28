'use client';

import React, { useMemo, useState } from 'react';
import { SearchX } from 'lucide-react';
import { useCatalog } from '@/components/CatalogContext';
import { useAppState } from '@/components/AppStateContext';
import CategoryChips from '@/app/components/CategoryChips';
import RestaurantFilters, { FilterState } from '@/app/components/RestaurantFilters';
import RestaurantCard from '@/app/components/RestaurantCard';
import EmptyState from '@/components/ui/EmptyState';

const defaultFilters: FilterState = {
  openNow: false,
  hasOffer: false,
  minRating: 0,
  maxTier: 3,
  sort: 'recommended',
};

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
  const [filters, setFilters] = useState<FilterState>(defaultFilters);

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
      if (filters.openNow && r.status === 'closed') return false;
      if (filters.hasOffer && !r.offer) return false;
      if (r.rating < filters.minRating) return false;
      if (r.priceTier > filters.maxTier) return false;
      return true;
    });
    if (filters.sort === 'rating') list = [...list].sort((a, b) => b.rating - a.rating);
    if (filters.sort === 'eta') list = [...list].sort((a, b) => a.etaMin - b.etaMin);
    if (filters.sort === 'fee') list = [...list].sort((a, b) => a.deliveryFee - b.deliveryFee);
    return list;
  }, [activeCategory, filters, query, searchIndex, restaurants]);

  const acceptingCount = visible.filter((r) => r.status !== 'closed').length;

  const clearAll = () => {
    setFilters(defaultFilters);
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

      <RestaurantFilters filters={filters} onChange={setFilters} onReset={() => setFilters(defaultFilters)} />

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
          title="No restaurants match these filters"
          description={
            query
              ? 'No restaurant or dish matches that search yet. Try a dish name, a cuisine or a restaurant name.'
              : 'Try removing a filter or switching cuisine — some restaurants only deliver to certain areas.'
          }
          actionLabel={query ? 'Clear search' : 'Clear all filters'}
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
