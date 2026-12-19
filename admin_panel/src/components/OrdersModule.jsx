import { useMemo, useState } from 'react';
import { MapPin, Package, Radio } from 'lucide-react';
import {
  ORDER_STATUS_OPTIONS,
  formatINR,
  formatShortDate,
} from '../utils/formatters';

const STATUS_BADGE_CLASSES = {
  Placed: 'bg-amber-50 text-amber-700 ring-amber-200/80',
  Dispatched: 'bg-blue-50 text-[#2563EB] ring-blue-200/80',
  Delivered: 'bg-emerald-50 text-emerald-700 ring-emerald-200/80',
};

export default function OrdersModule({
  orders,
  search,
  onStatusChange,
  compact = false,
}) {
  const [statusFilter, setStatusFilter] = useState('All');

  const filtered = useMemo(() => {
    const q = (search || '').trim().toLowerCase();
    return orders.filter((o) => {
      const normalizedStatus = ORDER_STATUS_OPTIONS.includes(o.status)
        ? o.status
        : 'Placed';
      if (statusFilter !== 'All' && normalizedStatus !== statusFilter) {
        return false;
      }
      if (!q) return true;
      const itemsText = (o.items || [])
        .map((item) => item?.name || '')
        .join(' ');
      return [
        o.orderId,
        o.docId,
        o.customerName,
        o.customerEmail,
        o.customerPhone,
        o.role,
        o.deliveryAddress,
        normalizedStatus,
        itemsText,
      ]
        .join(' ')
        .toLowerCase()
        .includes(q);
    });
  }, [orders, search, statusFilter]);

  const displayed = compact ? filtered.slice(0, 8) : filtered;

  return (
    <section className="overflow-hidden rounded-xl border border-[#E2E8F0] bg-white shadow-card">
      <div className="flex flex-col justify-between gap-3 border-b border-[#E2E8F0] px-5 py-4 sm:flex-row sm:items-center">
        <div className="flex items-center gap-2.5">
          <h2 className="text-sm font-bold tracking-tight text-slate-900 sm:text-base">
            Live Orders Command Center
          </h2>
          <span className="inline-flex items-center gap-1.5 rounded-full bg-emerald-50 px-2.5 py-0.5 text-[11px] font-semibold text-emerald-700 ring-1 ring-emerald-200/80">
            <Radio className="h-3 w-3 animate-pulse" />
            Real-Time
          </span>
        </div>

        <div className="flex flex-wrap items-center gap-1.5">
          {['All', ...ORDER_STATUS_OPTIONS].map((status) => {
            const active = statusFilter === status;
            return (
              <button
                key={status}
                type="button"
                onClick={() => setStatusFilter(status)}
                className={`rounded-lg px-2.5 py-1 text-xs font-medium transition ${
                  active
                    ? 'bg-[#0F172A] text-white'
                    : 'bg-[#F8FAFC] text-slate-600 ring-1 ring-[#E2E8F0] hover:bg-slate-100'
                }`}
              >
                {status}
              </button>
            );
          })}
        </div>
      </div>

      <div className="overflow-x-auto">
        <table className="min-w-full divide-y divide-[#E2E8F0] text-left text-sm">
          <thead className="bg-[#F8FAFC] text-[11px] font-semibold uppercase tracking-wider text-slate-500">
            <tr>
              <th className="px-5 py-3">Order ID</th>
              <th className="px-5 py-3">Customer / Dealer</th>
              <th className="px-5 py-3">Items &amp; Address</th>
              <th className="px-5 py-3">Total (₹)</th>
              <th className="px-5 py-3">Placed</th>
              <th className="px-5 py-3 text-right">Status</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {displayed.length === 0 ? (
              <tr>
                <td colSpan={6} className="px-5 py-12 text-center">
                  <div className="mx-auto flex h-10 w-10 items-center justify-center rounded-xl bg-slate-100 text-slate-400">
                    <Package className="h-5 w-5" />
                  </div>
                  <div className="mt-2.5 text-sm font-semibold text-slate-800">
                    No orders found
                  </div>
                  <p className="mt-0.5 text-xs text-slate-500">
                    New orders placed on the mobile app appear here instantly
                    without refreshing.
                  </p>
                </td>
              </tr>
            ) : (
              displayed.map((order) => {
                const currentStatus = ORDER_STATUS_OPTIONS.includes(order.status)
                  ? order.status
                  : 'Placed';
                const isDealer =
                  (order.role || '').toLowerCase() === 'dealer';
                const items = Array.isArray(order.items) ? order.items : [];
                const itemSummary =
                  items.length === 0
                    ? 'No item details'
                    : items
                        .map((item) => {
                          const qty = item.qty ?? item.quantity ?? 1;
                          return `${item.name || 'Item'} ×${qty}`;
                        })
                        .join(', ');

                return (
                  <tr
                    key={order.docId}
                    className="transition hover:bg-slate-50/70"
                  >
                    <td className="whitespace-nowrap px-5 py-3.5 align-top">
                      <div className="font-mono text-xs font-bold text-[#2563EB] tabular-nums">
                        {order.orderId || order.docId}
                      </div>
                      <span
                        className={`mt-1 inline-flex rounded-full px-2 py-0.5 text-[10px] font-semibold ring-1 ${
                          STATUS_BADGE_CLASSES[currentStatus] ||
                          STATUS_BADGE_CLASSES.Placed
                        }`}
                      >
                        {currentStatus}
                      </span>
                    </td>

                    <td className="px-5 py-3.5 align-top">
                      <div className="flex items-center gap-1.5">
                        <span className="font-semibold text-slate-900">
                          {order.customerName || 'Customer'}
                        </span>
                        <span
                          className={`rounded px-1.5 py-0.5 text-[10px] font-semibold uppercase ${
                            isDealer
                              ? 'bg-indigo-50 text-indigo-700'
                              : 'bg-slate-100 text-slate-600'
                          }`}
                        >
                          {isDealer ? 'Dealer' : 'Customer'}
                        </span>
                      </div>
                      <div className="mt-0.5 text-xs text-slate-500">
                        {order.customerEmail || '—'}
                      </div>
                      {order.customerPhone && (
                        <div className="text-[11px] text-slate-400">
                          {order.customerPhone}
                        </div>
                      )}
                    </td>

                    <td className="max-w-xs px-5 py-3.5 align-top">
                      <div
                        className="line-clamp-2 text-xs font-medium text-slate-800"
                        title={itemSummary}
                      >
                        {itemSummary}
                      </div>
                      <div className="mt-1 flex items-start gap-1 text-[11px] text-slate-500">
                        <MapPin className="mt-0.5 h-3 w-3 shrink-0 text-slate-400" />
                        <span className="line-clamp-2">
                          {order.deliveryAddress || 'Address not provided'}
                        </span>
                      </div>
                    </td>

                    <td className="whitespace-nowrap px-5 py-3.5 align-top font-bold tabular-nums text-slate-900">
                      {formatINR(order.totalAmount)}
                    </td>

                    <td className="whitespace-nowrap px-5 py-3.5 align-top text-xs text-slate-500 tabular-nums">
                      {formatShortDate(order.createdAt)}
                    </td>

                    <td className="whitespace-nowrap px-5 py-3.5 text-right align-top">
                      <select
                        value={currentStatus}
                        onChange={(e) => onStatusChange(order, e.target.value)}
                        aria-label={`Update status for ${order.orderId || order.docId}`}
                        className="rounded-lg border border-[#E2E8F0] bg-white px-3 py-1.5 text-xs font-semibold text-slate-800 shadow-sm outline-none transition hover:border-slate-300 focus:border-[#2563EB] focus:ring-2 focus:ring-[#2563EB]/15"
                      >
                        {ORDER_STATUS_OPTIONS.map((status) => (
                          <option key={status} value={status}>
                            {status}
                          </option>
                        ))}
                      </select>
                    </td>
                  </tr>
                );
              })
            )}
          </tbody>
        </table>
      </div>
    </section>
  );
}
