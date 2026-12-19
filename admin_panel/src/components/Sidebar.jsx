import {
  Droplets,
  LayoutDashboard,
  LogOut,
  Package,
  ShoppingBag,
  Users,
  Wrench,
  X,
} from 'lucide-react';

export const NAV_ITEMS = [
  { id: 'overview', label: 'Overview', icon: LayoutDashboard },
  { id: 'catalog', label: 'Product Catalog', icon: ShoppingBag },
  { id: 'orders', label: 'Live Orders', icon: Package },
  { id: 'dealers', label: 'Dealer Approvals', icon: Users },
  { id: 'service', label: 'Service & AMC', icon: Wrench },
];

export default function Sidebar({
  activeNav,
  onSelect,
  mobileOpen,
  onCloseMobile,
  counts,
  adminUser,
  onSignOut,
}) {
  const getBadge = (id) => {
    if (id === 'orders' && counts.orders > 0) {
      return { value: counts.orders, style: 'bg-slate-800 text-slate-200' };
    }
    if (id === 'dealers' && counts.pendingDealers > 0) {
      return {
        value: counts.pendingDealers,
        style: 'bg-amber-500/20 text-amber-300',
      };
    }
    if (id === 'service' && counts.openTickets > 0) {
      return {
        value: counts.openTickets,
        style: 'bg-blue-500/20 text-blue-300',
      };
    }
    if (id === 'catalog' && counts.products > 0) {
      return { value: counts.products, style: 'bg-slate-800 text-slate-300' };
    }
    return null;
  };

  const renderContent = (isMobile = false) => (
    <div className="flex h-full flex-col bg-[#0F172A] text-white">
      {/* Brand Header */}
      <div className="flex h-16 shrink-0 items-center justify-between border-b border-slate-800/80 px-5">
        <div className="flex items-center gap-2.5">
          <div className="flex h-8 w-8 items-center justify-center rounded-lg bg-[#2563EB] shadow-md shadow-blue-600/30">
            <Droplets className="h-[18px] w-[18px] text-white" />
          </div>
          <div className="leading-tight">
            <div className="text-sm font-bold tracking-tight text-white">
              AquaPure
            </div>
            <div className="text-[11px] font-medium text-slate-400">
              Admin Console
            </div>
          </div>
        </div>

        {isMobile && (
          <button
            type="button"
            onClick={onCloseMobile}
            aria-label="Close navigation menu"
            className="rounded-lg p-1.5 text-slate-400 transition hover:bg-slate-800 hover:text-white"
          >
            <X className="h-[18px] w-[18px]" />
          </button>
        )}
      </div>

      {/* Navigation Links */}
      <nav className="dark-scroll flex-1 space-y-1 overflow-y-auto px-3 py-4">
        <div className="mb-2 px-3 text-[10px] font-semibold uppercase tracking-widest text-slate-500">
          Workspace
        </div>
        {NAV_ITEMS.map((item) => {
          const Icon = item.icon;
          const active = activeNav === item.id;
          const badge = getBadge(item.id);
          return (
            <button
              key={item.id}
              type="button"
              onClick={() => {
                onSelect(item.id);
                if (isMobile) onCloseMobile();
              }}
              className={`group flex w-full items-center justify-between rounded-lg px-3 py-2.5 text-left text-[13px] font-medium transition ${
                active
                  ? 'bg-[#2563EB] text-white shadow-sm shadow-blue-600/25'
                  : 'text-slate-300 hover:bg-slate-800/75 hover:text-white'
              }`}
            >
              <span className="flex items-center gap-2.5">
                <Icon
                  className={`h-4 w-4 shrink-0 ${
                    active ? 'text-white' : 'text-slate-400 group-hover:text-slate-200'
                  }`}
                />
                <span>{item.label}</span>
              </span>
              {badge && (
                <span
                  className={`rounded-full px-2 py-0.5 text-[11px] font-semibold tabular-nums ${
                    active ? 'bg-white/20 text-white' : badge.style
                  }`}
                >
                  {badge.value}
                </span>
              )}
            </button>
          );
        })}

        <div className="mt-6 rounded-xl border border-slate-800 bg-slate-900/70 p-3.5">
          <div className="flex items-center gap-2 text-[11px] font-semibold text-slate-300">
            <span className="h-2 w-2 animate-pulse rounded-full bg-emerald-400" />
            Live Sync Active
          </div>
          <div className="mt-2 space-y-1 text-[11px] text-slate-400">
            <div className="flex items-center justify-between">
              <span>Firebase</span>
              <span className="font-mono text-slate-300">aquapure-16fa3</span>
            </div>
            <div className="flex items-center justify-between">
              <span>Cloudinary</span>
              <span className="font-mono text-slate-300">ehljk2aw</span>
            </div>
          </div>
        </div>
      </nav>

      {/* Admin Footer Profile */}
      <div className="shrink-0 border-t border-slate-800/80 p-3">
        <div className="flex items-center gap-2.5 rounded-lg px-2 py-2">
          <div className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-blue-600/25 text-xs font-bold text-blue-300">
            {(adminUser?.email?.[0] || 'A').toUpperCase()}
          </div>
          <div className="min-w-0 flex-1">
            <div className="truncate text-xs font-semibold text-white">
              {adminUser?.name || 'AquaPure Admin'}
            </div>
            <div className="truncate text-[11px] text-slate-400">
              {adminUser?.email || 'admin@aquapure.com'}
            </div>
          </div>
          <button
            type="button"
            onClick={onSignOut}
            title="Sign Out"
            aria-label="Sign Out"
            className="rounded-lg p-1.5 text-slate-400 transition hover:bg-slate-800 hover:text-rose-400"
          >
            <LogOut className="h-4 w-4" />
          </button>
        </div>
      </div>
    </div>
  );

  return (
    <>
      {/* Desktop Sticky Sidebar */}
      <aside className="sticky top-0 hidden h-screen w-64 shrink-0 border-r border-slate-800 lg:block">
        {renderContent(false)}
      </aside>

      {/* Mobile Drawer */}
      {mobileOpen && (
        <div className="fixed inset-0 z-50 flex lg:hidden">
          <div
            className="fixed inset-0 bg-slate-950/60 backdrop-blur-[2px]"
            onClick={onCloseMobile}
          />
          <aside className="relative z-10 h-full w-64 shadow-2xl">
            {renderContent(true)}
          </aside>
        </div>
      )}
    </>
  );
}
