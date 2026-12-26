'use client';

import React, { useState } from 'react';
import { MapPin, Home, Briefcase, Heart, AlertTriangle, Clock, Plus, Pencil, Trash2, Star } from 'lucide-react';
import { useAppState } from '@/components/AppStateContext';
import AddAddressModal from '@/components/AddAddressModal';

interface AddressPickerProps {
  outOfZone: boolean;
  restaurantName: string;
  zones: string[];
}

function iconForLabel(label: string): React.ReactNode {
  if (/home|house/i.test(label)) return <Home size={16} />;
  if (/office|work/i.test(label)) return <Briefcase size={16} />;
  return <Heart size={16} />;
}

export default function AddressPicker({ outOfZone, restaurantName, zones }: AddressPickerProps) {
  const { addresses, hasAddress, selectedAddress, selectAddress, removeAddress, setDefaultAddress } = useAppState();
  const [addOpen, setAddOpen] = useState(false);
  const [editing, setEditing] = useState<typeof selectedAddress | null>(null);

  return (
    <section aria-label="Delivery address" className="rounded-2xl border border-border bg-card p-5">
      <div className="mb-4 flex items-center justify-between">
        <h2 className="flex items-center gap-2 text-lg font-bold">
          <MapPin size={18} className="text-primary" />
          Delivery address
        </h2>
        <button
          type="button"
          onClick={() => setAddOpen(true)}
          className="flex items-center gap-1 text-xs font-bold text-primary transition-opacity hover:opacity-80"
        >
          <Plus size={13} />
          Add new
        </button>
      </div>

      <div className="grid grid-cols-1 gap-3 md:grid-cols-3 lg:grid-cols-1 xl:grid-cols-3">
        {addresses.map((addr) => {
          const checked = addr.id === selectedAddress.id;
          return (
            <label
              key={addr.id}
              className={`flex cursor-pointer flex-col gap-2 rounded-xl border p-4 transition-all duration-150 ${
                checked ? 'border-primary bg-primary/5' : 'border-border hover:border-primary/40'
              }`}
            >
              <span className="flex items-center justify-between">
                <span className="flex items-center gap-2 text-sm font-bold">
                  <span className={checked ? 'text-primary' : 'text-muted-foreground'}>{iconForLabel(addr.label)}</span>
                  {addr.label}
                </span>
                <input
                  type="radio"
                  name="delivery-address"
                  checked={checked}
                  onChange={() => selectAddress(addr.id)}
                  className="h-4 w-4 accent-primary"
                  aria-label={`Deliver to ${addr.label}`}
                />
              </span>
              <span className="text-xs text-muted-foreground">{addr.line}</span>
              <span className="text-xs font-semibold">{addr.area}</span>
              {addr.note && <span className="text-[11px] italic text-muted-foreground">Note: {addr.note}</span>}
              {addr.isDefault && (
                <span className="w-fit rounded-full bg-secondary px-2 py-0.5 text-[10px] font-bold text-secondary-foreground">
                  Default
                </span>
              )}
              <div className="mt-auto flex items-center gap-1 border-t border-border pt-2">
                <button
                  type="button"
                  onClick={(event) => {
                    event.preventDefault();
                    event.stopPropagation();
                    setEditing(addr);
                  }}
                  className="rounded-full p-1.5 text-muted-foreground hover:bg-muted hover:text-foreground"
                  aria-label={`Edit ${addr.label}`}
                >
                  <Pencil size={13} />
                </button>
                {!addr.isDefault && (
                  <button
                    type="button"
                    onClick={(event) => {
                      event.preventDefault();
                      event.stopPropagation();
                      setDefaultAddress(addr.id);
                    }}
                    className="rounded-full p-1.5 text-muted-foreground hover:bg-muted hover:text-primary"
                    aria-label={`Set ${addr.label} as default`}
                  >
                    <Star size={13} />
                  </button>
                )}
                <button
                  type="button"
                  onClick={(event) => {
                    event.preventDefault();
                    event.stopPropagation();
                    removeAddress(addr.id);
                  }}
                  className="ml-auto rounded-full p-1.5 text-muted-foreground hover:bg-destructive/10 hover:text-destructive"
                  aria-label={`Delete ${addr.label}`}
                >
                  <Trash2 size={13} />
                </button>
              </div>
            </label>
          );
        })}
      </div>

      {!hasAddress ? (
        <div className="fade-in mt-4 flex items-start gap-3 rounded-xl bg-muted p-4 text-sm">
          <MapPin size={18} className="mt-0.5 shrink-0 text-primary" />
          <div>
            <p className="font-bold">No delivery address yet</p>
            <p className="mt-0.5 text-xs text-muted-foreground">
              Tap “Add new” above and enter where we should deliver your order.
            </p>
          </div>
        </div>
      ) : outOfZone ? (
        <div className="fade-in mt-4 flex items-start gap-3 rounded-xl bg-destructive/10 p-4 text-sm">
          <AlertTriangle size={18} className="mt-0.5 shrink-0 text-destructive" />
          <div>
            <p className="font-bold text-destructive">{restaurantName} doesn&apos;t deliver to this address</p>
            <p className="mt-0.5 text-xs text-foreground">
              Their delivery zones: {zones.join(', ')}. Choose a different address to continue.
            </p>
          </div>
        </div>
      ) : (
        <p className="mt-4 flex items-center gap-2 text-xs text-muted-foreground">
          <Clock size={13} className="text-accent" />
          <span>
            Inside {restaurantName}&apos;s delivery zone · the restaurant arranges delivery directly
          </span>
        </p>
      )}

      <AddAddressModal open={addOpen} onClose={() => setAddOpen(false)} />
      <AddAddressModal
        open={editing !== null}
        address={editing}
        onClose={() => setEditing(null)}
      />
    </section>
  );
}
