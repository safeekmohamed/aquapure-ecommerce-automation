import { useMemo, useState } from 'react';
import { CalendarClock, CheckCircle2, MapPin, Wrench } from 'lucide-react';

export default function ServiceDeskModule({ tickets, search, onCompleteTicket }) {
  const [filter, setFilter] = useState('All'); // 'All' | 'Open' | 'Completed'

  const filtered = useMemo(() => {
    const q = (search || '').trim().toLowerCase();
    return tickets.filter((ticket) => {
      const completed = (ticket.status || '').toLowerCase() === 'completed';
      if (filter === 'Open' && completed) return false;
      if (filter === 'Completed' && !completed) return false;
      if (!q) return true;
      return [
        ticket.bookingId,
        ticket.docId,
        ticket.customerName,
        ticket.phone,
        ticket.productName,
        ticket.issueType,
        ticket.address,
        ticket.preferredDate,
      ]
        .join(' ')
        .toLowerCase()
        .includes(q);
    });
  }, [tickets, search, filter]);

  const completedCount = tickets.filter(
    (t) => (t.status || '').toLowerCase() === 'completed',
  ).length;
  const openCount = tickets.length - completedCount;

  return (
    <section className="overflow-hidden rounded-xl border border-[#E2E8F0] bg-white shadow-card">
      <div className="flex flex-col justify-between gap-3 border-b border-[#E2E8F0] px-5 py-4 sm:flex-row sm:items-center">
        <div>
          <h2 className="text-sm font-bold tracking-tight text-slate-900 sm:text-base">
            Service &amp; AMC Desk
          </h2>
          <p className="mt-0.5 text-xs text-slate-500">
            Live customer installation, filter change, TDS check &amp; AMC
            bookings from Firestore.
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-1.5">
          {[
            { id: 'All', label: `All (${tickets.length})` },
            { id: 'Open', label: `Open (${openCount})` },
            { id: 'Completed', label: `Completed (${completedCount})` },
          ].map((tab) => (
            <button
              key={tab.id}
              type="button"
              onClick={() => setFilter(tab.id)}
              className={`rounded-lg px-2.5 py-1 text-xs font-medium transition ${
                filter === tab.id
                  ? 'bg-[#0F172A] text-white'
                  : 'bg-[#F8FAFC] text-slate-600 ring-1 ring-[#E2E8F0] hover:bg-slate-100'
              }`}
            >
              {tab.label}
            </button>
          ))}
        </div>
      </div>

      {filtered.length === 0 ? (
        <div className="px-5 py-12 text-center">
          <div className="mx-auto flex h-10 w-10 items-center justify-center rounded-xl bg-slate-100 text-slate-400">
            <Wrench className="h-5 w-5" />
          </div>
          <div className="mt-2.5 text-sm font-semibold text-slate-800">
            No service requests found
          </div>
          <p className="mt-0.5 text-xs text-slate-500">
            Customer bookings submitted via Service Desk will show up live here.
          </p>
        </div>
      ) : (
        <div className="divide-y divide-slate-100">
          {filtered.map((ticket) => {
            const isCompleted =
              (ticket.status || '').toLowerCase() === 'completed';
            return (
              <div
                key={ticket.docId}
                className="flex flex-col justify-between gap-4 px-5 py-4 transition hover:bg-slate-50/70 sm:flex-row sm:items-center"
              >
                <div className="min-w-0 space-y-1.5">
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="font-mono text-xs font-bold text-[#2563EB]">
                      {ticket.bookingId || ticket.docId}
                    </span>
                    <span className="text-sm font-bold text-slate-900">
                      {ticket.issueType || 'General Service'}
                    </span>
                    <span
                      className={`rounded-full px-2.5 py-0.5 text-[10px] font-semibold ring-1 ${
                        isCompleted
                          ? 'bg-emerald-50 text-emerald-700 ring-emerald-200/80'
                          : 'bg-blue-50 text-[#2563EB] ring-blue-200/80'
                      }`}
                    >
                      {ticket.status || 'Scheduled'}
                    </span>
                  </div>

                  <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-slate-600">
                    <span className="font-medium text-slate-800">
                      {ticket.customerName || 'Customer'}
                      {ticket.phone ? ` · ${ticket.phone}` : ''}
                    </span>
                    {ticket.productName && (
                      <span className="rounded bg-slate-100 px-1.5 py-0.5 text-[11px] font-medium text-slate-600">
                        {ticket.productName}
                      </span>
                    )}
                    <span className="inline-flex items-center gap-1 text-slate-500">
                      <CalendarClock className="h-3.5 w-3.5 text-slate-400" />
                      Slot: {ticket.preferredDate || 'Not specified'}
                    </span>
                  </div>

                  {ticket.address && (
                    <div className="flex items-start gap-1 text-xs text-slate-500">
                      <MapPin className="mt-0.5 h-3.5 w-3.5 shrink-0 text-slate-400" />
                      <span>{ticket.address}</span>
                    </div>
                  )}

                  {ticket.notes && (
                    <p className="text-[11px] italic text-slate-400">
                      Note: {ticket.notes}
                    </p>
                  )}
                </div>

                <div className="shrink-0">
                  {isCompleted ? (
                    <span className="inline-flex items-center gap-1.5 rounded-lg bg-emerald-50 px-3 py-1.5 text-xs font-semibold text-emerald-700 ring-1 ring-emerald-200/80">
                      <CheckCircle2 className="h-3.5 w-3.5" />
                      Completed
                    </span>
                  ) : (
                    <button
                      type="button"
                      onClick={() => onCompleteTicket(ticket)}
                      className="inline-flex items-center gap-1.5 rounded-lg bg-[#2563EB] px-3.5 py-2 text-xs font-semibold text-white shadow-sm transition hover:bg-blue-700"
                    >
                      <CheckCircle2 className="h-3.5 w-3.5" />
                      Mark Completed
                    </button>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}
    </section>
  );
}
