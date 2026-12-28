'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { ChevronDown, ClipboardList, RefreshCw, Star, XCircle } from 'lucide-react';
import EmptyState from '@/components/ui/EmptyState';
import { useCatalog } from '@/components/CatalogContext';
import { supabase } from '@/lib/supabase';
import { formatPKR } from '@/lib/mockData';
import { cancelOrder as cancelRemoteOrder } from '@/lib/orders';

interface OrderLine {
  id: string;
  name: string;
  quantity: number;
  line_total: number;
}

interface OrderRow {
  id: string;
  reference: string;
  restaurant_id: string;
  status: string;
  total: number;
  payment_method: string;
  delivery_address: string;
  placed_at: string;
  order_items: OrderLine[];
  rating?: number | null;
  reviewComment?: string | null;
}

const STATUS_LABEL: Record<string, string> = {
  placed: 'Waiting for restaurant',
  confirmed: 'Accepted',
  preparing: 'Preparing',
  on_the_way: 'Out for delivery',
  delivered: 'Delivered',
  cancelled: 'Cancelled',
};

const STATUS_STYLE: Record<string, string> = {
  placed: 'bg-warning/15 text-foreground',
  confirmed: 'bg-primary/15 text-primary',
  preparing: 'bg-primary/15 text-primary',
  on_the_way: 'bg-primary/15 text-primary',
  delivered: 'bg-accent text-accent-foreground',
  cancelled: 'bg-destructive/10 text-destructive',
};

// How many of the 5 steps are done for each status (used for the little progress bar).
const STATUS_PROGRESS: Record<string, number> = {
  placed: 1,
  confirmed: 2,
  preparing: 3,
  on_the_way: 4,
  delivered: 5,
};

function formatDate(value: string): string {
  const d = new Date(value);
  if (Number.isNaN(d.getTime())) return '';
  return d.toLocaleString('en-PK', {
    day: 'numeric',
    month: 'short',
    hour: 'numeric',
    minute: '2-digit',
  });
}

export default function MyOrders() {
  const { restaurants } = useCatalog();
  const [orders, setOrders] = useState<OrderRow[] | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [openId, setOpenId] = useState<string | null>(null);
  const [submittingReview, setSubmittingReview] = useState<string | null>(null);
  const [reviewError, setReviewError] = useState<string | null>(null);
  const [cancellingOrderId, setCancellingOrderId] = useState<string | null>(null);
  const [cancelError, setCancelError] = useState<{ orderId: string; message: string } | null>(null);

  const load = useCallback(async () => {
    // Only look at orders if this browser already has a guest session (it gets one when ordering).
    const { data: sessionData } = await supabase.auth.getSession();
    if (!sessionData.session) {
      setOrders([]);
      return;
    }
    const { data, error: loadError } = await supabase
      .from('orders')
      .select(
        'id, reference, restaurant_id, status, total, payment_method, delivery_address, placed_at, order_items(id, name, quantity, line_total)'
      )
      .order('placed_at', { ascending: false })
      .limit(50);
    if (loadError) {
      setError(loadError.message);
      return;
    }
    setError(null);
    const rows = (data ?? []) as unknown as OrderRow[];
    try {
      const ids = rows.map((row) => row.id);
      if (ids.length > 0) {
        const { data: reviews } = await supabase
          .from('order_reviews')
          .select('order_id, rating, comment')
          .in('order_id', ids);
        const reviewByOrder = new Map(
          (reviews ?? []).map((review) => [
            String(review.order_id),
            { rating: Number(review.rating), comment: review.comment as string | null },
          ])
        );
        setOrders(
          rows.map((row) => ({
            ...row,
            rating: reviewByOrder.get(row.id)?.rating,
            reviewComment: reviewByOrder.get(row.id)?.comment,
          }))
        );
        return;
      }
    } catch {
      // Reviews are optional; order history should still load.
    }
    setOrders(rows);
  }, []);

  useEffect(() => {
    load();
    // Live: when a restaurant changes an order, refresh the list.
    const channel = supabase
      .channel('my-orders-live')
      .on('postgres_changes', { event: 'UPDATE', schema: 'public', table: 'orders' }, () => load())
      .subscribe();
    // Backup in case the live connection drops.
    const timer = setInterval(load, 15_000);
    return () => {
      clearInterval(timer);
      supabase.removeChannel(channel);
    };
  }, [load]);

  const restaurantName = (id: string) => restaurants.find((r) => r.id === id)?.name ?? 'Restaurant';

  const submitReview = async (order: OrderRow, rating: number) => {
    setSubmittingReview(order.id);
    setReviewError(null);
    try {
      const { error: reviewError } = await supabase.rpc('submit_order_review', {
        p_order_id: order.id,
        p_rating: rating,
        p_comment: null,
      });
      if (reviewError) throw reviewError;
      setOrders(
        (current) =>
          current?.map((row) => (row.id === order.id ? { ...row, rating } : row)) ?? current
      );
    } catch (error) {
      setReviewError(error instanceof Error ? error.message : 'Could not save the review.');
    } finally {
      setSubmittingReview(null);
    }
  };

  const cancelOrder = async (order: OrderRow) => {
    if (!window.confirm(`Cancel your order from ${restaurantName(order.restaurant_id)}?`)) return;
    setCancellingOrderId(order.id);
    setCancelError(null);
    try {
      await cancelRemoteOrder(order.id);
      setOrders(
        (current) =>
          current?.map((row) => (row.id === order.id ? { ...row, status: 'cancelled' } : row)) ??
          current
      );
    } catch (error) {
      setCancelError({
        orderId: order.id,
        message: error instanceof Error ? error.message : 'Could not cancel the order.',
      });
      try {
        await load();
      } catch (refreshError) {
        setError(
          refreshError instanceof Error
            ? `Could not refresh order status: ${refreshError.message}`
            : 'Could not refresh order status.'
        );
      }
    } finally {
      setCancellingOrderId(null);
    }
  };

  return (
    <div className="mx-auto max-w-3xl space-y-5 py-2">
      <div className="flex items-center justify-between">
        <h1 className="text-2xl font-extrabold">My orders</h1>
        <button
          type="button"
          onClick={load}
          className="inline-flex items-center gap-1.5 rounded-full border border-border px-3.5 py-2 text-xs font-bold transition-all hover:bg-muted active:scale-95"
        >
          <RefreshCw size={13} />
          Refresh
        </button>
      </div>

      {error && (
        <p className="rounded-xl border border-destructive bg-destructive/10 px-4 py-3 text-sm">
          Could not load your orders: {error}
        </p>
      )}

      {orders === null && !error && (
        <p className="py-10 text-center text-sm font-semibold text-muted-foreground">
          Loading your orders…
        </p>
      )}

      {orders !== null && orders.length === 0 && !error && (
        <EmptyState
          icon={<ClipboardList size={26} />}
          title="No orders yet"
          description="Orders you place on this device will show up here, and you can follow them live."
          actionLabel="Browse restaurants"
          actionHref="/"
        />
      )}

      <ul className="space-y-3">
        {orders?.map((o) => {
          const open = openId === o.id;
          const done = STATUS_PROGRESS[o.status] ?? 0;
          const cancelled = o.status === 'cancelled';
          return (
            <li key={o.id} className="overflow-hidden rounded-2xl border border-border bg-card">
              <button
                type="button"
                onClick={() => setOpenId(open ? null : o.id)}
                className="flex w-full items-center gap-3 p-4 text-left"
                aria-expanded={open}
              >
                <div className="min-w-0 flex-1">
                  <p className="truncate text-sm font-extrabold">
                    {restaurantName(o.restaurant_id)}
                  </p>
                  <p className="text-xs text-muted-foreground">
                    {o.reference} · {formatDate(o.placed_at)}
                  </p>
                  <span
                    className={`mt-2 inline-block rounded-full px-2.5 py-1 text-[11px] font-bold ${STATUS_STYLE[o.status] ?? 'bg-muted'}`}
                  >
                    {STATUS_LABEL[o.status] ?? o.status}
                  </span>
                </div>
                <div className="text-right">
                  <p className="text-sm font-extrabold tabular">{formatPKR(o.total)}</p>
                  <ChevronDown
                    size={18}
                    className={`ml-auto mt-1 text-muted-foreground transition-transform ${open ? 'rotate-180' : ''}`}
                  />
                </div>
              </button>

              {!cancelled && (
                <div className="mx-4 mb-4 flex gap-1" aria-hidden="true">
                  {[0, 1, 2, 3, 4].map((i) => (
                    <span
                      key={i}
                      className={`h-1.5 flex-1 rounded-full transition-colors duration-500 ${i < done ? 'bg-accent' : 'bg-border'}`}
                    />
                  ))}
                </div>
              )}

              {o.status === 'placed' && (
                <div className="mx-4 mb-4">
                  <button
                    type="button"
                    disabled={cancellingOrderId !== null}
                    onClick={() => cancelOrder(o)}
                    className="inline-flex items-center gap-1.5 rounded-full border border-destructive/40 px-3.5 py-2 text-xs font-bold text-destructive transition-colors hover:bg-destructive/10 disabled:cursor-wait disabled:opacity-60"
                  >
                    {cancellingOrderId === o.id ? (
                      <RefreshCw size={13} className="animate-spin" />
                    ) : (
                      <XCircle size={14} />
                    )}
                    Cancel order
                  </button>
                  {cancelError?.orderId === o.id && (
                    <p className="mt-2 text-xs font-semibold text-destructive" role="alert">
                      {cancelError.message}
                    </p>
                  )}
                </div>
              )}

              {open && (
                <div className="space-y-3 border-t border-border bg-muted/40 p-4 text-sm">
                  <ul className="space-y-1.5">
                    {o.order_items?.map((line) => (
                      <li key={line.id} className="flex justify-between gap-3">
                        <span>
                          {line.quantity} × {line.name}
                        </span>
                        <span className="tabular font-semibold">{formatPKR(line.line_total)}</span>
                      </li>
                    ))}
                  </ul>
                  <p className="text-xs text-muted-foreground">
                    <span className="font-bold text-foreground">Delivering to:</span>{' '}
                    {o.delivery_address}
                  </p>
                  <p className="text-xs text-muted-foreground">
                    <span className="font-bold text-foreground">Payment:</span> {o.payment_method}
                  </p>
                  {o.status === 'delivered' && (
                    <div className="rounded-xl border border-border bg-card p-3">
                      {o.rating ? (
                        <div className="flex items-center gap-2 text-xs font-bold">
                          <span>Your rating:</span>
                          {[1, 2, 3, 4, 5].map((rating) => (
                            <Star
                              key={rating}
                              size={15}
                              className={
                                rating <= o.rating! ? 'fill-warning text-warning' : 'text-border'
                              }
                            />
                          ))}
                        </div>
                      ) : (
                        <div className="space-y-2">
                          <p className="text-xs font-bold">How was your order?</p>
                          <div className="flex items-center gap-1">
                            {[1, 2, 3, 4, 5].map((rating) => (
                              <button
                                key={rating}
                                type="button"
                                disabled={submittingReview === o.id}
                                onClick={() => submitReview(o, rating)}
                                className="rounded-full p-1 text-muted-foreground transition-colors hover:text-warning disabled:opacity-50"
                                aria-label={`Rate ${rating} stars`}
                              >
                                <Star size={20} />
                              </button>
                            ))}
                          </div>
                        </div>
                      )}
                    </div>
                  )}
                  {reviewError && (
                    <p className="text-xs font-semibold text-destructive">{reviewError}</p>
                  )}
                </div>
              )}
            </li>
          );
        })}
      </ul>
    </div>
  );
}
