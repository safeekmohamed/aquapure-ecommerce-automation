import { IndianRupee, Package, UserCheck, Wrench } from 'lucide-react';
import { formatINR } from '../utils/formatters';

export default function KpiCards({ kpis }) {
  const cards = [
    {
      label: 'Total Revenue',
      value: formatINR(kpis.totalRevenue),
      meta: `${kpis.liveOrders} total order${kpis.liveOrders === 1 ? '' : 's'}`,
      icon: IndianRupee,
      iconClass: 'bg-blue-50 text-[#2563EB] ring-blue-100',
    },
    {
      label: 'Live Orders Count',
      value: String(kpis.liveOrders),
      meta: `${kpis.placedOrders} placed · ${kpis.dispatchedOrders} dispatched`,
      icon: Package,
      iconClass: 'bg-indigo-50 text-indigo-600 ring-indigo-100',
    },
    {
      label: 'Approved Dealers',
      value: String(kpis.approvedDealers),
      meta:
        kpis.pendingDealers > 0
          ? `${kpis.pendingDealers} awaiting approval`
          : `All ${kpis.totalDealers} verified`,
      icon: UserCheck,
      iconClass: 'bg-emerald-50 text-emerald-600 ring-emerald-100',
    },
    {
      label: 'Open Service Tickets',
      value: String(kpis.openTickets),
      meta: `${kpis.totalTickets} total booking${kpis.totalTickets === 1 ? '' : 's'}`,
      icon: Wrench,
      iconClass: 'bg-amber-50 text-amber-600 ring-amber-100',
    },
  ];

  return (
    <section className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
      {cards.map((card) => {
        const Icon = card.icon;
        return (
          <div
            key={card.label}
            className="rounded-xl border border-[#E2E8F0] bg-white p-5 shadow-card transition hover:border-slate-300"
          >
            <div className="flex items-start justify-between gap-3">
              <div>
                <div className="text-xs font-medium text-slate-500">
                  {card.label}
                </div>
                <div className="mt-2 text-2xl font-extrabold tracking-tight text-slate-900 tabular-nums">
                  {card.value}
                </div>
              </div>
              <div
                className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-lg ring-1 ${card.iconClass}`}
              >
                <Icon className="h-[18px] w-[18px]" />
              </div>
            </div>
            <div className="mt-3 text-xs text-slate-500">{card.meta}</div>
          </div>
        );
      })}
    </section>
  );
}
