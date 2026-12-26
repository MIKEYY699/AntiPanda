'use client';

import React, { useMemo } from 'react';
import Link from 'next/link';
import { ArrowRight, Gift, Percent, Timer } from 'lucide-react';
import VerifiedBadge from '@/components/ui/VerifiedBadge';
import { formatPKR, type Offer } from '@/lib/mockData';
import { useCatalog } from '@/components/CatalogContext';

const toneClasses: Record<Offer['tone'], string> = {
  primary: 'hero-gradient text-primary-foreground',
  accent: 'olive-gradient text-accent-foreground',
  warning: 'bg-warning text-warning-foreground',
};

const toneIcon: Record<Offer['tone'], React.ReactNode> = {
  primary: <Percent size={18} />,
  accent: <Timer size={18} />,
  warning: <Gift size={18} />,
};

const MAX_DEALS = 1;

// Real deals: every card is an offer a restaurant created in the owner app.
// Nothing here is typed in by hand, so it always matches the database.
export default function DealsBento() {
  const { restaurants, getMenu } = useCatalog();

  const deals = useMemo(
    () =>
      restaurants
        .flatMap((restaurant) => (getMenu(restaurant.id)?.offers ?? []).map((offer) => ({ offer, restaurant })))
        .slice(0, MAX_DEALS),
    [restaurants, getMenu]
  );

  // No offers yet: hide the whole section instead of showing made-up deals.
  if (deals.length === 0) return null;
  const { offer, restaurant } = deals[0];

  return (
    <section aria-label="Deals from restaurants">
    <Link
      href={`/restaurant-menu?r=${restaurant.slug}`}
      className={`group relative flex min-h-[150px] w-full flex-col justify-between overflow-hidden rounded-3xl p-5 transition-transform duration-200 hover:-translate-y-0.5 ${toneClasses[offer.tone]}`}
    >
            <div className="blob-primary absolute inset-0" />
            <div className="relative flex items-start justify-between gap-3">
              <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-background text-foreground">
                {toneIcon[offer.tone]}
              </span>
              {offer.expiresIn && (
                <span className="rounded-full bg-background px-2.5 py-0.5 text-xs font-bold text-foreground">
                  {offer.expiresIn}
                </span>
              )}
            </div>

            <div className="relative mt-4">
              <p className="flex items-center gap-1.5 text-xs font-semibold opacity-90">
                {restaurant.name}
                {restaurant.verified && (
                  <span className="rounded-full bg-background p-0.5">
                    <VerifiedBadge />
                  </span>
                )}
              </p>
              <h3 className="mt-1 text-xl font-extrabold">{offer.title}</h3>
              {offer.description && <p className="mt-1 text-sm opacity-90">{offer.description}</p>}
              <div className="mt-3 flex flex-wrap items-center gap-2 text-xs font-bold">
                {offer.code && (
                  <span className="rounded-full border border-dashed border-current px-3 py-1">Code {offer.code}</span>
                )}
                {offer.minSpend ? <span className="opacity-90">Min. order {formatPKR(offer.minSpend)}</span> : null}
                <span className="ml-auto inline-flex items-center gap-1 transition-all group-hover:gap-2">
                  Order now
                  <ArrowRight size={14} />
                </span>
              </div>
            </div>
      </Link>
    </section>
  );
}
