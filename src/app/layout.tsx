import React from 'react';
import type { Metadata, Viewport } from 'next';
import { Plus_Jakarta_Sans } from 'next/font/google';
import '../styles/tailwind.css';
import { CartProvider } from '@/components/CartContext';
import { CatalogProvider } from '@/components/CatalogContext';
import { AppStateProvider } from '@/components/AppStateContext';
import NativeShell from '@/components/NativeShell';

const isMobileBuild = process.env.BUILD_TARGET === 'mobile';

const plusJakartaSans = Plus_Jakarta_Sans({
  subsets: ['latin'],
  weight: ['400', '500', '600', '700', '800'],
  variable: '--font-plus-jakarta-sans',
  display: 'swap',
});

export const viewport: Viewport = {
  width: 'device-width',
  initialScale: 1,
  // Lay out edge-to-edge under notches / home indicators; components pad with env(safe-area-inset-*).
  viewportFit: 'cover',
  themeColor: '#FAF7F2',
  ...(isMobileBuild && { maximumScale: 1, userScalable: false }),
};

export const metadata: Metadata = {
  title: 'DirectBite — Order Straight From Local Restaurants',
  description:
    'DirectBite connects you with verified local restaurants that prepare and deliver every order themselves — no middleman fleet.',
  icons: {
    icon: [{ url: '/favicon.ico', type: 'image/x-icon' }],
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" className={plusJakartaSans.variable}>
      <body className={plusJakartaSans.className}>
        <CatalogProvider>
          <CartProvider>
            <AppStateProvider>{children}</AppStateProvider>
          </CartProvider>
        </CatalogProvider>
        <NativeShell />
      </body>
    </html>
  );
}