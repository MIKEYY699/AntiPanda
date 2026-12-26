'use client';

// Temporary page to check that the database is connected.
// Open http://localhost:4028/db-test while the app is running.
// You can delete the whole "db-test" folder once everything shows green.

import React, { useEffect, useState } from 'react';
import { supabase, isSupabaseConfigured } from '@/lib/supabase';

type Result = { ok: boolean; title: string; detail: string };

function explain(message: string): string {
  const m = message.toLowerCase();
  if (m.includes('invalid api key') || m.includes('jwt')) {
    return 'The key in .env.local looks wrong. Copy the Publishable key again (not the Secret key).';
  }
  if (m.includes('failed to fetch') || m.includes('networkerror')) {
    return 'Cannot reach Supabase. Check the Project URL in .env.local, your internet, and that the project is not paused.';
  }
  if (m.includes('schema cache') || m.includes('does not exist') || m.includes('permission denied')) {
    return 'The tables are missing. Run the SQL setup file in the Supabase SQL Editor first.';
  }
  return message;
}

export default function DbTestPage() {
  const [results, setResults] = useState<Result[] | null>(null);

  useEffect(() => {
    async function run() {
      const out: Result[] = [];

      if (!isSupabaseConfigured) {
        out.push({
          ok: false,
          title: 'Settings file',
          detail:
            'The Project URL and key are not filled in. Open .env.local, paste your values, then stop and restart the app.',
        });
        setResults(out);
        return;
      }
      out.push({ ok: true, title: 'Settings file', detail: 'Project URL and key found.' });

      const rest = await supabase.from('restaurants').select('name').order('sort_order');
      out.push(
        rest.error
          ? { ok: false, title: 'Restaurants', detail: explain(rest.error.message) }
          : {
              ok: (rest.data?.length ?? 0) > 0,
              title: 'Restaurants',
              detail: rest.data?.length
                ? `${rest.data.length} found: ${rest.data.map((r) => r.name).join(', ')}`
                : 'Connected, but the table is empty. Run the SQL setup file again on a new project.',
            }
      );

      const items = await supabase.from('menu_items').select('id', { count: 'exact', head: true });
      out.push(
        items.error
          ? { ok: false, title: 'Menu items', detail: explain(items.error.message) }
          : { ok: (items.count ?? 0) > 0, title: 'Menu items', detail: `${items.count ?? 0} dishes found.` }
      );

      // Privacy check: a visitor who is not signed in must NOT be able to read orders.
      const orders = await supabase.from('orders').select('id').limit(1);
      const hidden = Boolean(orders.error) || (orders.data?.length ?? 0) === 0;
      out.push({
        ok: hidden,
        title: 'Orders are private',
        detail: hidden ? 'Visitors cannot read orders. Good.' : 'Warning: orders are readable by anyone.',
      });

      setResults(out);
    }
    run();
  }, []);

  return (
    <main className="mx-auto max-w-xl space-y-4 p-6">
      <h1 className="text-2xl font-bold">Database connection test</h1>
      {!results && <p>Checking…</p>}
      {results?.map((r) => (
        <div
          key={r.title}
          className={`rounded-xl border p-4 ${r.ok ? 'border-green-600 bg-green-50' : 'border-red-600 bg-red-50'}`}
        >
          <p className="font-bold">
            {r.ok ? '✅' : '❌'} {r.title}
          </p>
          <p className="mt-1 text-sm">{r.detail}</p>
        </div>
      ))}
    </main>
  );
}
