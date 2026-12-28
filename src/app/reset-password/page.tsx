'use client';

import { useState } from 'react';
import { createClient } from '@supabase/supabase-js';

export default function ResetPasswordPage() {
  const [password, setPassword] = useState('');
  const [again, setAgain] = useState('');
  const [message, setMessage] = useState('');
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState(false);
  const [client] = useState(() =>
    createClient(
      process.env.NEXT_PUBLIC_SUPABASE_URL || 'http://missing.invalid',
      process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY ||
        process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY ||
        'missing',
      // keep this separate from any account already signed in on the website
      { auth: { persistSession: false } }
    )
  );
  const [verified, setVerified] = useState(false);

  async function save() {
    setMessage('');
    if (password.length < 6) return setMessage('Use at least 6 characters.');
    if (password !== again) return setMessage('The two passwords do not match.');
    setBusy(true);
    try {
      // The link can be checked only once, so remember that it passed
      if (!verified) {
        const token = new URLSearchParams(window.location.search).get('token_hash');
        if (!token) return setMessage('Open this page from the link in your email.');
        const { error } = await client.auth.verifyOtp({ type: 'recovery', token_hash: token });
        if (error) return setMessage(error.message);
        setVerified(true);
      }
      const { error } = await client.auth.updateUser({ password });
      if (error) return setMessage(error.message);
      setDone(true);
    } finally {
      setBusy(false);
    }
  }

  const box = { display: 'block', width: '100%', padding: 12, marginTop: 12, border: '1px solid #ccc', borderRadius: 10 };

  return (
    <main style={{ maxWidth: 360, margin: '60px auto', padding: 20 }}>
      <h1 style={{ fontSize: 24, fontWeight: 700 }}>New password</h1>
      {done ? (
        <p style={{ marginTop: 16 }}>Password changed. Go back to the app and sign in.</p>
      ) : (
        <>
          <input type="password" placeholder="New password" value={password}
            onChange={(e) => setPassword(e.target.value)} style={box} />
          <input type="password" placeholder="Type it again" value={again}
            onChange={(e) => setAgain(e.target.value)} style={box} />
          <button onClick={save} disabled={busy}
            style={{ ...box, background: '#C8421B', color: '#fff', border: 'none', fontWeight: 700 }}>
            {busy ? 'Saving…' : 'Save password'}
          </button>
          {message && <p style={{ marginTop: 12, color: '#B3261E' }}>{message}</p>}
        </>
      )}
    </main>
  );
}
