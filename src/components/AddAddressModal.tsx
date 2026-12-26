'use client';

import React, { useEffect, useMemo, useState } from 'react';
import Modal from '@/components/ui/Modal';
import { useAppState } from '@/components/AppStateContext';
import { useCatalog } from '@/components/CatalogContext';

interface AddAddressModalProps {
  open: boolean;
  onClose: () => void;
  address?: {
    id: string;
    label: string;
    line: string;
    area: string;
    note: string;
  } | null;
}

const emptyForm = { label: '', line: '', area: '', note: '' };

export default function AddAddressModal({ open, onClose, address = null }: AddAddressModalProps) {
  const { addAddress, updateAddress } = useAppState();
  const { restaurants } = useCatalog();
  const [form, setForm] = useState(emptyForm);
  const [error, setError] = useState<string | null>(null);

  const knownAreas = useMemo(
    () => Array.from(new Set(restaurants.flatMap((r) => r.zones))).sort(),
    [restaurants]
  );

  useEffect(() => {
    if (!open) return;
    setForm(address ? {
      label: address.label,
      line: address.line,
      area: address.area,
      note: address.note,
    } : emptyForm);
    setError(null);
  }, [open, address]);

  const update = (field: keyof typeof emptyForm, value: string) => {
    setForm((prev) => ({ ...prev, [field]: value }));
    if (error) setError(null);
  };

  const submit = (event: React.FormEvent) => {
    event.preventDefault();
    if (!form.label.trim() || !form.line.trim() || !form.area.trim()) {
      setError('Add a label, street address and area so the restaurant can find you.');
      return;
    }
    const input = {
      label: form.label.trim(),
      line: form.line.trim(),
      area: form.area.trim(),
      note: form.note.trim(),
    };
    if (address) updateAddress(address.id, input);
    else addAddress(input);
    onClose();
  };

  return (
    <Modal open={open} onClose={onClose} title={address ? 'Edit delivery address' : 'Add a delivery address'}>
      <form onSubmit={submit} className="space-y-4">
        <div>
          <label htmlFor="addr-label" className="mb-1 block text-sm font-bold">
            Label
          </label>
          <input
            id="addr-label"
            type="text"
            value={form.label}
            onChange={(e) => update('label', e.target.value)}
            placeholder="Home, Office…"
            className="w-full rounded-xl border border-border bg-background px-4 py-2.5 text-sm outline-none transition-all placeholder:text-muted-foreground focus:border-primary focus:ring-2 focus:ring-primary/20"
          />
        </div>

        <div>
          <label htmlFor="addr-line" className="mb-1 block text-sm font-bold">
            Street address
          </label>
          <input
            id="addr-line"
            type="text"
            value={form.line}
            onChange={(e) => update('line', e.target.value)}
            placeholder="House / flat, street, block"
            className="w-full rounded-xl border border-border bg-background px-4 py-2.5 text-sm outline-none transition-all placeholder:text-muted-foreground focus:border-primary focus:ring-2 focus:ring-primary/20"
          />
        </div>

        <div>
          <label htmlFor="addr-area" className="mb-1 block text-sm font-bold">
            Area
          </label>
          <input
            id="addr-area"
            type="text"
            list="known-areas"
            value={form.area}
            onChange={(e) => update('area', e.target.value)}
            placeholder="Start typing your area"
            className="w-full rounded-xl border border-border bg-background px-4 py-2.5 text-sm outline-none transition-all placeholder:text-muted-foreground focus:border-primary focus:ring-2 focus:ring-primary/20"
          />
          <datalist id="known-areas">
            {knownAreas.map((area) => (
              <option key={area} value={area} />
            ))}
          </datalist>
          <p className="mt-1 text-[11px] text-muted-foreground">
            Use an area the restaurant delivers to so it can accept your order.
          </p>
        </div>

        <div>
          <label htmlFor="addr-note" className="mb-1 block text-sm font-bold">
            Delivery note <span className="font-medium text-muted-foreground">(optional)</span>
          </label>
          <textarea
            id="addr-note"
            value={form.note}
            onChange={(e) => update('note', e.target.value.slice(0, 140))}
            rows={2}
            placeholder="Gate colour, landmark, call on arrival…"
            className="w-full resize-none rounded-xl border border-border bg-background px-4 py-2.5 text-sm outline-none transition-all placeholder:text-muted-foreground focus:border-primary focus:ring-2 focus:ring-primary/20"
          />
        </div>

        {error && <p className="text-xs font-semibold text-destructive">{error}</p>}

        <div className="flex gap-2 pt-1">
          <button
            type="button"
            onClick={onClose}
            className="flex-1 rounded-full border border-border px-5 py-2.5 text-sm font-bold transition-colors hover:bg-muted active:scale-95"
          >
            Cancel
          </button>
          <button
            type="submit"
            className="flex-1 rounded-full bg-primary px-5 py-2.5 text-sm font-bold text-primary-foreground transition-all hover:opacity-90 active:scale-95"
          >
            Save address
          </button>
        </div>
      </form>
    </Modal>
  );
}
