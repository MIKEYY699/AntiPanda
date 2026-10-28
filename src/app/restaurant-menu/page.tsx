import React, { Suspense } from 'react';
import AppLayout from '@/components/AppLayout';
import MenuScreen from '@/app/restaurant-menu/components/MenuScreen';

export default function RestaurantMenuPage() {
  return (
    <AppLayout>
      <Suspense fallback={<div className="py-20 text-center text-sm text-muted-foreground">Loading menu…</div>}>
        <MenuScreen />
      </Suspense>
    </AppLayout>
  );
}
