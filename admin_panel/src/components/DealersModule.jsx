import { useMemo, useState } from 'react';
import { Building2, CheckCircle2, ShieldAlert, Store } from 'lucide-react';

export default function DealersModule({ dealers, search, onToggleApproval }) {
  const [filter, setFilter] = useState('All'); // 'All' | 'Pending' | 'Approved'

  const filtered = useMemo(() => {
    const q = (search || '').trim().toLowerCase();
    return dealers.filter((dealer) => {
      const approved = Boolean(dealer.dealerApproved ?? dealer.isApproved);
      if (filter === 'Pending' && approved) return false;
      if (filter === 'Approved' && !approved) return false;
      if (!q) return true;
      return [
        dealer.name,
        dealer.shopName,
        dealer.gstin,
        dealer.email,
        dealer.phone,
        dealer.referralCode,
      ]
        .join(' ')
        .toLowerCase()
        .includes(q);
    });
  }, [dealers, search, filter]);

  const approvedCount = dealers.filter((d) =>
    Boolean(d.dealerApproved ?? d.isApproved),
  ).length;
  const pendingCount = dealers.length - approvedCount;

  return (
    <section className="overflow-hidden rounded-xl border border-[#E2E8F0] bg-white shadow-card">
      <div className="flex flex-col justify-between gap-3 border-b border-[#E2E8F0] px-5 py-4 sm:flex-row sm:items-center">
        <div>
          <h2 className="text-sm font-bold tracking-tight text-slate-900 sm:text-base">
            Dealer Partner Approvals
          </h2>
          <p className="mt-0.5 text-xs text-slate-500">
            Updates <code className="font-mono text-[11px]">dealerApproved</code>{' '}
            in Firestore instantly to unlock 30% wholesale pricing.
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-1.5">
          {[
            { id: 'All', label: `All (${dealers.length})` },
            { id: 'Pending', label: `Pending (${pendingCount})` },
            { id: 'Approved', label: `Approved (${approvedCount})` },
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

      <div className="overflow-x-auto">
        <table className="min-w-full divide-y divide-[#E2E8F0] text-left text-sm">
          <thead className="bg-[#F8FAFC] text-[11px] font-semibold uppercase tracking-wider text-slate-500">
            <tr>
              <th className="px-5 py-3">Dealer Name</th>
              <th className="px-5 py-3">Shop / Agency</th>
              <th className="px-5 py-3">GSTIN</th>
              <th className="px-5 py-3">Email &amp; Phone</th>
              <th className="px-5 py-3">Status</th>
              <th className="px-5 py-3 text-right">Action</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {filtered.length === 0 ? (
              <tr>
                <td colSpan={6} className="px-5 py-12 text-center">
                  <div className="mx-auto flex h-10 w-10 items-center justify-center rounded-xl bg-slate-100 text-slate-400">
                    <Store className="h-5 w-5" />
                  </div>
                  <div className="mt-2.5 text-sm font-semibold text-slate-800">
                    No dealer accounts found
                  </div>
                  <p className="mt-0.5 text-xs text-slate-500">
                    Registered dealer partners (`role == &apos;dealer&apos;`)
                    will appear here in real time.
                  </p>
                </td>
              </tr>
            ) : (
              filtered.map((dealer) => {
                const approved = Boolean(
                  dealer.dealerApproved ?? dealer.isApproved,
                );
                return (
                  <tr
                    key={dealer.docId}
                    className="transition hover:bg-slate-50/70"
                  >
                    <td className="px-5 py-3.5">
                      <div className="font-semibold text-slate-900">
                        {dealer.name || 'Unnamed Dealer'}
                      </div>
                      {dealer.referralCode && (
                        <div className="font-mono text-[10px] text-slate-400">
                          Ref: {dealer.referralCode}
                        </div>
                      )}
                    </td>

                    <td className="px-5 py-3.5">
                      <div className="flex items-center gap-1.5 text-xs font-medium text-slate-800">
                        <Building2 className="h-3.5 w-3.5 shrink-0 text-slate-400" />
                        <span>{dealer.shopName || '—'}</span>
                      </div>
                    </td>

                    <td className="whitespace-nowrap px-5 py-3.5 font-mono text-xs text-slate-600">
                      {dealer.gstin || '—'}
                    </td>

                    <td className="px-5 py-3.5">
                      <div className="text-xs font-medium text-slate-800">
                        {dealer.email || '—'}
                      </div>
                      <div className="text-[11px] text-slate-400">
                        {dealer.phone || '—'}
                      </div>
                    </td>

                    <td className="whitespace-nowrap px-5 py-3.5">
                      <span
                        className={`inline-flex items-center gap-1 rounded-full px-2.5 py-0.5 text-[11px] font-semibold ring-1 ${
                          approved
                            ? 'bg-emerald-50 text-emerald-700 ring-emerald-200/80'
                            : 'bg-amber-50 text-amber-700 ring-amber-200/80'
                        }`}
                      >
                        {approved ? (
                          <>
                            <CheckCircle2 className="h-3 w-3" />
                            Approved
                          </>
                        ) : (
                          <>
                            <ShieldAlert className="h-3 w-3" />
                            Pending
                          </>
                        )}
                      </span>
                    </td>

                    <td className="whitespace-nowrap px-5 py-3.5 text-right">
                      {approved ? (
                        <button
                          type="button"
                          onClick={() => onToggleApproval(dealer, false)}
                          className="rounded-lg border border-rose-200 bg-rose-50 px-3 py-1.5 text-xs font-semibold text-rose-700 transition hover:bg-rose-100"
                        >
                          Revoke
                        </button>
                      ) : (
                        <button
                          type="button"
                          onClick={() => onToggleApproval(dealer, true)}
                          className="rounded-lg bg-emerald-600 px-3.5 py-1.5 text-xs font-semibold text-white shadow-sm transition hover:bg-emerald-700"
                        >
                          Approve
                        </button>
                      )}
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
