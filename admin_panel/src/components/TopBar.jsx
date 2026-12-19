import { useEffect, useRef, useState } from 'react';
import {
  Bell,
  CheckCheck,
  Menu,
  Package,
  Plus,
  Search,
  Store,
  Wrench,
} from 'lucide-react';
import { NAV_ITEMS } from './Sidebar';
import { formatShortDate } from '../utils/formatters';

const ALERT_STYLES = {
  order: {
    icon: Package,
    box: 'bg-blue-50 text-[#2563EB] ring-blue-100',
    tag: 'Live Orders',
  },
  dealer: {
    icon: Store,
    box: 'bg-amber-50 text-amber-600 ring-amber-100',
    tag: 'Dealer Approvals',
  },
  service: {
    icon: Wrench,
    box: 'bg-indigo-50 text-indigo-600 ring-indigo-100',
    tag: 'Service & AMC',
  },
};

export default function TopBar({
  activeNav,
  search,
  onSearchChange,
  onOpenMobileMenu,
  onAddProduct,
  notifications = [],
  readIds = [],
  onSelectNotification,
  onMarkAllRead,
  sessionMode,
}) {
  const [notifOpen, setNotifOpen] = useState(false);
  const dropdownRef = useRef(null);

  const current = NAV_ITEMS.find((item) => item.id === activeNav);

  const subtitles = {
    overview: 'Real-time KPIs, incoming orders, dealer approvals & service desk.',
    catalog: 'Add, edit, delete products and upload photos directly to Cloudinary.',
    orders: 'Instant onSnapshot order stream synced with the AquaPure mobile app.',
    dealers: 'Review dealer registrations and toggle wholesale pricing access.',
    service: 'Manage installation, repair, filter replacement, and AMC requests.',
  };

  const readSet = new Set(readIds);
  const unreadCount = notifications.filter((n) => !readSet.has(n.id)).length;

  useEffect(() => {
    if (!notifOpen) return undefined;

    const handleClickOutside = (event) => {
      if (dropdownRef.current && !dropdownRef.current.contains(event.target)) {
        setNotifOpen(false);
      }
    };

    const handleEsc = (event) => {
      if (event.key === 'Escape') setNotifOpen(false);
    };

    document.addEventListener('mousedown', handleClickOutside);
    document.addEventListener('keydown', handleEsc);
    return () => {
      document.removeEventListener('mousedown', handleClickOutside);
      document.removeEventListener('keydown', handleEsc);
    };
  }, [notifOpen]);

  return (
    <header className="sticky top-0 z-30 border-b border-[#E2E8F0] bg-white/95 backdrop-blur">
      <div className="flex h-16 items-center justify-between gap-3 px-4 sm:px-6 lg:px-8">
        <div className="flex min-w-0 items-center gap-3">
          <button
            type="button"
            onClick={onOpenMobileMenu}
            aria-label="Open navigation menu"
            className="inline-flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border border-[#E2E8F0] bg-white text-slate-600 transition hover:bg-slate-50 lg:hidden"
          >
            <Menu className="h-[18px] w-[18px]" />
          </button>

          <div className="min-w-0">
            <div className="flex items-center gap-2">
              <h1 className="truncate text-base font-bold tracking-tight text-slate-900 sm:text-lg">
                {current?.label || 'Overview'}
              </h1>
              {sessionMode === 'demo' && (
                <span className="hidden rounded-full border border-blue-200 bg-blue-50 px-2 py-0.5 text-[10px] font-semibold text-[#2563EB] sm:inline-flex">
                  Demo Session
                </span>
              )}
            </div>
            <p className="hidden truncate text-xs text-slate-500 sm:block">
              {subtitles[activeNav]}
            </p>
          </div>
        </div>

        <div className="flex items-center gap-2.5">
          <div className="relative hidden md:block md:w-64 lg:w-72">
            <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400" />
            <input
              type="text"
              value={search}
              onChange={(e) => onSearchChange(e.target.value)}
              placeholder="Search orders, products, dealers..."
              className="w-full rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] py-2 pl-9 pr-3 text-xs text-slate-900 outline-none transition placeholder:text-slate-400 focus:border-[#2563EB] focus:bg-white focus:ring-2 focus:ring-[#2563EB]/15"
            />
          </div>

          <button
            type="button"
            onClick={onAddProduct}
            className="inline-flex shrink-0 items-center gap-1.5 rounded-lg bg-[#2563EB] px-3 py-2 text-xs font-semibold text-white shadow-sm transition hover:bg-blue-700"
          >
            <Plus className="h-3.5 w-3.5" />
            <span className="hidden sm:inline">Add Product</span>
          </button>

          {/* Interactive Notification Bell & Live Alerts Dropdown */}
          <div className="relative" ref={dropdownRef}>
            <button
              type="button"
              onClick={() => setNotifOpen((prev) => !prev)}
              aria-label="Open live notifications"
              aria-expanded={notifOpen}
              className={`relative flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border transition ${
                notifOpen
                  ? 'border-[#2563EB] bg-blue-50 text-[#2563EB]'
                  : 'border-[#E2E8F0] bg-white text-slate-600 hover:bg-slate-50'
              }`}
              title={
                unreadCount > 0
                  ? `${unreadCount} unread alert(s)`
                  : 'All caught up'
              }
            >
              <Bell className="h-4 w-4" />
              {unreadCount > 0 && (
                <span className="absolute -right-1 -top-1 flex h-4 min-w-[16px] items-center justify-center rounded-full bg-rose-500 px-1 text-[10px] font-bold text-white tabular-nums">
                  {unreadCount > 9 ? '9+' : unreadCount}
                </span>
              )}
            </button>

            {notifOpen && (
              <div className="absolute right-0 mt-2 w-[320px] overflow-hidden rounded-xl border border-[#E2E8F0] bg-white shadow-elevated sm:w-[376px]">
                {/* Dropdown Header */}
                <div className="flex items-center justify-between border-b border-slate-100 px-4 py-3">
                  <div className="flex items-center gap-2">
                    <span className="text-sm font-bold text-slate-900">
                      Live Notifications
                    </span>
                    {unreadCount > 0 ? (
                      <span className="rounded-full bg-rose-50 px-2 py-0.5 text-[10px] font-bold text-rose-600 ring-1 ring-rose-200/80 tabular-nums">
                        {unreadCount} new
                      </span>
                    ) : (
                      <span className="rounded-full bg-emerald-50 px-2 py-0.5 text-[10px] font-semibold text-emerald-700 ring-1 ring-emerald-200/80">
                        All read
                      </span>
                    )}
                  </div>

                  <button
                    type="button"
                    disabled={unreadCount === 0}
                    onClick={() => onMarkAllRead?.()}
                    className="inline-flex items-center gap-1 rounded-md px-2 py-1 text-[11px] font-semibold text-[#2563EB] transition hover:bg-blue-50 disabled:cursor-not-allowed disabled:text-slate-400 disabled:hover:bg-transparent"
                  >
                    <CheckCheck className="h-3.5 w-3.5" />
                    Mark all read
                  </button>
                </div>

                {/* Live Alerts Feed */}
                <div className="max-h-[360px] divide-y divide-slate-100 overflow-y-auto">
                  {notifications.length === 0 ? (
                    <div className="px-4 py-10 text-center">
                      <div className="mx-auto flex h-10 w-10 items-center justify-center rounded-xl bg-slate-100 text-slate-400">
                        <Bell className="h-5 w-5" />
                      </div>
                      <div className="mt-2.5 text-xs font-semibold text-slate-700">
                        All caught up
                      </div>
                      <p className="mt-0.5 text-[11px] text-slate-400">
                        New orders, pending dealers &amp; service requests will
                        appear here live.
                      </p>
                    </div>
                  ) : (
                    notifications.map((item) => {
                      const style = ALERT_STYLES[item.type] || ALERT_STYLES.order;
                      const Icon = style.icon;
                      const unread = !readSet.has(item.id);
                      return (
                        <button
                          key={item.id}
                          type="button"
                          onClick={() => {
                            onSelectNotification?.(item);
                            setNotifOpen(false);
                          }}
                          className={`flex w-full items-start gap-3 px-4 py-3 text-left transition hover:bg-slate-50 ${
                            unread ? 'bg-blue-50/40' : 'bg-white'
                          }`}
                        >
                          <div
                            className={`mt-0.5 flex h-8 w-8 shrink-0 items-center justify-center rounded-lg ring-1 ${style.box}`}
                          >
                            <Icon className="h-4 w-4" />
                          </div>

                          <div className="min-w-0 flex-1">
                            <div className="flex items-start justify-between gap-2">
                              <span
                                className={`truncate text-xs ${
                                  unread
                                    ? 'font-bold text-slate-900'
                                    : 'font-semibold text-slate-700'
                                }`}
                              >
                                {item.title}
                              </span>
                              {unread && (
                                <span className="mt-1 h-2 w-2 shrink-0 rounded-full bg-[#2563EB]" />
                              )}
                            </div>
                            <p className="mt-0.5 truncate text-[11px] text-slate-500">
                              {item.subtitle}
                            </p>
                            <div className="mt-1 flex items-center justify-between gap-2 text-[10px]">
                              <span className="font-semibold text-[#2563EB]">
                                View {style.tag} →
                              </span>
                              <span className="tabular-nums text-slate-400">
                                {formatShortDate(item.timestamp)}
                              </span>
                            </div>
                          </div>
                        </button>
                      );
                    })
                  )}
                </div>

                {/* Footer */}
                <div className="flex items-center justify-between border-t border-slate-100 bg-[#F8FAFC] px-4 py-2 text-[10.5px] text-slate-500">
                  <span className="inline-flex items-center gap-1.5">
                    <span className="h-1.5 w-1.5 rounded-full bg-emerald-500" />
                    Real-time Firestore feed
                  </span>
                  <button
                    type="button"
                    onClick={() => setNotifOpen(false)}
                    className="font-semibold text-slate-600 hover:text-slate-900"
                  >
                    Close
                  </button>
                </div>
              </div>
            )}
          </div>
        </div>
      </div>

      {/* Mobile Search Bar */}
      <div className="border-t border-slate-100 px-4 py-2.5 md:hidden">
        <div className="relative">
          <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400" />
          <input
            type="text"
            value={search}
            onChange={(e) => onSearchChange(e.target.value)}
            placeholder="Search orders, products, dealers..."
            className="w-full rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] py-2 pl-9 pr-3 text-xs text-slate-900 outline-none transition placeholder:text-slate-400 focus:border-[#2563EB] focus:bg-white focus:ring-2 focus:ring-[#2563EB]/15"
          />
        </div>
      </div>
    </header>
  );
}
