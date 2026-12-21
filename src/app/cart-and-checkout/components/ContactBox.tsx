'use client';

import React, { useState } from 'react';
import { User } from 'lucide-react';

export interface ContactDetails {
  name: string;
  phone: string;
}

interface ContactBoxProps {
  value: ContactDetails;
  onChange: (next: ContactDetails) => void;
}

export function isContactValid(c: ContactDetails): boolean {
  return c.name.trim().length >= 2 && c.phone.replace(/\D/g, '').length >= 10;
}

const inputClass = (invalid: boolean) =>
  `w-full rounded-xl border bg-background px-4 py-2.5 text-sm font-semibold outline-none transition-all placeholder:font-medium placeholder:text-muted-foreground focus:ring-2 ${
    invalid ? 'border-destructive focus:ring-destructive/20' : 'border-border focus:border-primary focus:ring-primary/20'
  }`;

// Who the restaurant should call or hand the order to.
export default function ContactBox({ value, onChange }: ContactBoxProps) {
  const [touched, setTouched] = useState({ name: false, phone: false });
  const nameInvalid = touched.name && value.name.trim().length < 2;
  const phoneInvalid = touched.phone && value.phone.replace(/\D/g, '').length < 10;

  return (
    <section aria-label="Contact details" className="rounded-2xl border border-border bg-card p-5">
      <h2 className="mb-1 flex items-center gap-2 text-lg font-bold">
        <User size={18} className="text-primary" />
        Your contact details
      </h2>
      <p className="mb-4 text-xs text-muted-foreground">The restaurant uses these to reach you about your delivery.</p>

      <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
        <div>
          <label htmlFor="contact-name" className="mb-1 block text-sm font-bold">
            Full name
          </label>
          <input
            id="contact-name"
            type="text"
            autoComplete="name"
            placeholder="e.g. Ali Khan"
            value={value.name}
            onChange={(e) => onChange({ ...value, name: e.target.value })}
            onBlur={() => setTouched((t) => ({ ...t, name: true }))}
            className={inputClass(nameInvalid)}
          />
          {nameInvalid && <p className="mt-1 text-xs font-semibold text-destructive">Enter your name</p>}
        </div>
        <div>
          <label htmlFor="contact-phone" className="mb-1 block text-sm font-bold">
            Phone number
          </label>
          <input
            id="contact-phone"
            type="tel"
            inputMode="tel"
            autoComplete="tel"
            placeholder="03XX XXXXXXX"
            value={value.phone}
            onChange={(e) => onChange({ ...value, phone: e.target.value })}
            onBlur={() => setTouched((t) => ({ ...t, phone: true }))}
            className={inputClass(phoneInvalid)}
          />
          {phoneInvalid && <p className="mt-1 text-xs font-semibold text-destructive">Enter a valid phone number</p>}
        </div>
      </div>
    </section>
  );
}
