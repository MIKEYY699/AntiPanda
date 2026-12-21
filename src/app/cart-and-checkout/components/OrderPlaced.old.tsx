'use client';

import React from 'react';
import Link from 'next/link';
import { CheckCircle2, Clock, ChefHat, PackageCheck, Bike, Home, MapPin, CreditCard } from 'lucide-react';
import { formatPKR } from '@/lib/mockData';


interface OrderPlacedProps {
  reference: string;
  total: number;
  paymentLabel: string;
  address: string;
  restaurantName: string;
  etaMin: number;
  etaMax: number;
}

const steps = [
  { id: 'step-saved', label: 'Order saved', hint: 'Stored on this device', icon: CheckCircle2 },
  { id: 'step-confirmed', label: 'Restaurant confirms', hint: 'Not connected in this demo', icon: Clock },
  { id: 'step-preparing', label: 'Preparing', hint: 'Your food is being made', icon: ChefHat },
  { id: 'step-ready', label: 'Ready', hint: 'Packed and ready to leave', icon: PackageCheck },
  { id: 'step-delivery', label: 'Out for delivery', hint: 'Restaurant delivery staff', icon: Bike },
  { id: 'step-delivered', label: 'Delivered', hint: 'Enjoy your meal', icon: Home },
];

export default function OrderPlaced({ reference, total, paymentLabel, address, restaurantName, etaMin, etaMax }: OrderPlacedProps) {
  // Only the local save is complete; restaurant confirmation is not wired up yet.
  const currentIndex = 0;

  return (
    <div className="mx-auto max-w-3xl space-y-6 py-4">
      <div className="slide-up rounded-3xl bg-accent p-8 text-center text-accent-foreground">
        <span className="mx-auto flex h-16 w-16 items-center justify-center rounded-full bg-background text-accent">
          <CheckCircle2 size={34} />
        </span>
        <h1 className="mt-4 text-2xl font-extrabold md:text-3xl">Order saved for {restaurantName}</h1>
        <p className="mt-2 text-sm opacity-90">
          Reference <span className="font-extrabold tracking-wide tabular">{reference}</span> · Estimated{' '}
          <span className="font-bold tabular">
            {etaMin}–{etaMax} min
          </span>{' '}
          after confirmation
        </p>
      </div>

      <div className="fade-in flex items-center gap-3 rounded-2xl border border-warning bg-warning/15 p-4 text-sm">
        <Clock size={20} className="shrink-0" />
        <p>
          This demo saves your order on this device only. Nothing has been sent to{' '}
          <span className="font-bold">{restaurantName}</span> and no payment has been taken. Call the restaurant to
          confirm availability and delivery.
        </p>
      </div>

      <section aria-label="Order progress" className="rounded-2xl border border-border bg-card p-6">
        <h2 className="mb-5 text-lg font-bold">Order progress</h2>
        <ol className="space-y-0">
          {steps.map((step, i) => {
            const done = i < currentIndex;
            const active = i === currentIndex;
            const Icon = step.icon;
            return (
              <li key={step.id} className="relative flex gap-4 pb-6 last:pb-0">
                {i < steps.length - 1 && (
                  <span
                    className={`absolute left-5 top-10 h-[calc(100%-2.5rem)] w-0.5 transition-colors duration-500 ${
                      done ? 'bg-accent' : 'bg-border'
                    }`}
                  />
                )}
                <span
                  className={`relative z-10 flex h-10 w-10 shrink-0 items-center justify-center rounded-full transition-all duration-500 ${
                    done
                      ? 'bg-accent text-accent-foreground'
                      : active
                        ? 'bg-primary text-primary-foreground ring-4 ring-primary/20'
                        : 'bg-muted text-muted-foreground'
                  }`}
                >
                  <Icon size={18} />
                </span>
                <div className="pt-1.5">
                  <p className={`text-sm font-bold ${!done && !active ? 'text-muted-foreground' : ''}`}>{step.label}</p>
                  <p className="text-xs text-muted-foreground">{active ? 'In progress · ' : ''}{step.hint}</p>
                </div>
              </li>
            );
          })}
        </ol>
        <p className="mt-5 rounded-xl bg-secondary px-4 py-3 text-xs text-secondary-foreground">
          Live delivery status is not connected in this demo. DirectBite does not operate its own riders or show GPS
          tracking — {restaurantName} arranges delivery directly.
        </p>
      </section>

      <section aria-label="Order details" className="grid grid-cols-1 gap-4 sm:grid-cols-3">
        <div className="rounded-2xl border border-border bg-card p-4">
          <p className="flex items-center gap-1.5 text-xs font-semibold text-muted-foreground">
            <CreditCard size={13} />
            Total · payment
          </p>
          <p className="mt-1 text-lg font-extrabold tabular">{formatPKR(total)}</p>
          <p className="text-xs text-muted-foreground">{paymentLabel}</p>
        </div>
        <div className="rounded-2xl border border-border bg-card p-4 sm:col-span-2">
          <p className="flex items-center gap-1.5 text-xs font-semibold text-muted-foreground">
            <MapPin size={13} />
            Delivering to
          </p>
          <p className="mt-1 text-sm font-bold">{address}</p>
        </div>
      </section>

      <div className="flex flex-col gap-3 sm:flex-row">
        <Link
          href="/"
          className="flex flex-1 items-center justify-center rounded-full bg-primary px-5 py-3 text-sm font-bold text-primary-foreground transition-all duration-150 hover:opacity-90 active:scale-95"
        >
          Back to home
        </Link>
        <Link
          href="/"
          className="flex flex-1 items-center justify-center rounded-full border border-border px-5 py-3 text-sm font-bold transition-all duration-150 hover:bg-muted active:scale-95"
        >
          Order something else
        </Link>
      </div>
    </div>
  );
}