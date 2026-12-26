import React from 'react';
import AppLayout from '@/components/AppLayout';
import AddressSearchBar from '@/app/components/AddressSearchBar';
import DealsBento from '@/app/components/DealsBento';
import DiscoveryBoard from '@/app/components/DiscoveryBoard';

export default function HomeScreenPage() {
  return (
    <AppLayout>
      <div className="space-y-8">
        <AddressSearchBar />
        <DealsBento />
        <DiscoveryBoard />
      </div>
    </AppLayout>
  );
}