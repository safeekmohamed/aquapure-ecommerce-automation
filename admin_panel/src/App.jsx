import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  onAuthStateChanged,
  signInWithEmailAndPassword,
  signOut,
} from 'firebase/auth';
import {
  collection,
  deleteDoc,
  doc,
  onSnapshot,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
} from 'firebase/firestore';
import { AlertCircle } from 'lucide-react';
import { auth, db } from './firebase';
import LoginScreen from './components/LoginScreen';
import Sidebar from './components/Sidebar';
import TopBar from './components/TopBar';
import KpiCards from './components/KpiCards';
import ProductCatalogModule from './components/ProductCatalogModule';
import ProductModal from './components/ProductModal';
import OrdersModule from './components/OrdersModule';
import DealersModule from './components/DealersModule';
import ServiceDeskModule from './components/ServiceDeskModule';
import Toast from './components/Toast';
import { formatINR, toDate } from './utils/formatters';

const DEMO_STORAGE_KEY = 'aquapure_admin_session';
const READ_NOTIFS_KEY = 'aquapure_admin_read_notifs';
const ADMIN_EMAIL = 'admin@aquapure.com';
const ADMIN_DEMO_PASS = 'admin123';

export default function App() {
  const [adminUser, setAdminUser] = useState(null);
  const [sessionMode, setSessionMode] = useState(null); // 'firebase' | 'demo'
  const [authReady, setAuthReady] = useState(false);
  const [authBusy, setAuthBusy] = useState(false);
  const [authError, setAuthError] = useState('');

  const [activeNav, setActiveNav] = useState('overview');
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const [search, setSearch] = useState('');

  const [orders, setOrders] = useState([]);
  const [dealers, setDealers] = useState([]);
  const [tickets, setTickets] = useState([]);
  const [products, setProducts] = useState([]);
  const [syncError, setSyncError] = useState('');

  const [modalOpen, setModalOpen] = useState(false);
  const [modalMode, setModalMode] = useState('add'); // 'add' | 'edit'
  const [editingProduct, setEditingProduct] = useState(null);

  const [toast, setToast] = useState(null);
  const toastTimerRef = useRef(null);
  const [readNotifIds, setReadNotifIds] = useState(() => {
    try {
      const saved = localStorage.getItem(READ_NOTIFS_KEY);
      const parsed = saved ? JSON.parse(saved) : [];
      return Array.isArray(parsed) ? parsed : [];
    } catch {
      return [];
    }
  });

  const showToast = useCallback((message, type = 'success') => {
    if (toastTimerRef.current) clearTimeout(toastTimerRef.current);
    setToast({ message, type });
    toastTimerRef.current = setTimeout(() => setToast(null), 3200);
  }, []);

  useEffect(() => {
    return () => {
      if (toastTimerRef.current) clearTimeout(toastTimerRef.current);
    };
  }, []);

  // Restore Firebase Auth or Demo Admin Session
  useEffect(() => {
    const unsub = onAuthStateChanged(auth, (user) => {
      if (user) {
        setAdminUser({
          uid: user.uid,
          email: user.email || ADMIN_EMAIL,
          name: user.displayName || 'AquaPure Admin',
        });
        setSessionMode('firebase');
        localStorage.removeItem(DEMO_STORAGE_KEY);
      } else {
        try {
          const saved = localStorage.getItem(DEMO_STORAGE_KEY);
          if (saved) {
            const parsed = JSON.parse(saved);
            if (parsed?.email) {
              setAdminUser(parsed);
              setSessionMode('demo');
            }
          }
        } catch {
          localStorage.removeItem(DEMO_STORAGE_KEY);
        }
      }
      setAuthReady(true);
    });

    return () => unsub();
  }, []);

  // Live Firestore onSnapshot Listeners
  useEffect(() => {
    if (!adminUser) return undefined;

    setSyncError('');
    const handleListenerError = (label) => (err) => {
      console.error(`Firestore ${label} listener error:`, err);
      setSyncError(
        `Sync warning (${label}): ${err?.message || 'Check Firestore security rules.'}`,
      );
    };

    const unsubOrders = onSnapshot(
      collection(db, 'orders'),
      (snapshot) => {
        const list = snapshot.docs.map((d) => ({ docId: d.id, ...d.data() }));
        list.sort(
          (a, b) => toDate(b.createdAt).getTime() - toDate(a.createdAt).getTime(),
        );
        setOrders(list);
      },
      handleListenerError('orders'),
    );

    const dealersQuery = query(
      collection(db, 'users'),
      where('role', '==', 'dealer'),
    );
    const unsubDealers = onSnapshot(
      dealersQuery,
      (snapshot) => {
        const list = snapshot.docs.map((d) => ({ docId: d.id, ...d.data() }));
        list.sort(
          (a, b) => toDate(b.createdAt).getTime() - toDate(a.createdAt).getTime(),
        );
        setDealers(list);
      },
      handleListenerError('dealers'),
    );

    const unsubTickets = onSnapshot(
      collection(db, 'service_bookings'),
      (snapshot) => {
        const list = snapshot.docs.map((d) => ({ docId: d.id, ...d.data() }));
        list.sort(
          (a, b) => toDate(b.createdAt).getTime() - toDate(a.createdAt).getTime(),
        );
        setTickets(list);
      },
      handleListenerError('service_bookings'),
    );

    const unsubProducts = onSnapshot(
      collection(db, 'products'),
      (snapshot) => {
        const list = snapshot.docs.map((d) => ({ docId: d.id, ...d.data() }));
        list.sort((a, b) => (a.name || '').localeCompare(b.name || ''));
        setProducts(list);
      },
      handleListenerError('products'),
    );

    return () => {
      unsubOrders();
      unsubDealers();
      unsubTickets();
      unsubProducts();
    };
  }, [adminUser]);

  const handleLogin = async ({ email, password, isDemoClick }) => {
    setAuthBusy(true);
    setAuthError('');

    const normalizedEmail = email.trim().toLowerCase();
    const isDemoCreds =
      normalizedEmail === ADMIN_EMAIL && password === ADMIN_DEMO_PASS;

    try {
      const cred = await signInWithEmailAndPassword(
        auth,
        email.trim(),
        password,
      );
      setAdminUser({
        uid: cred.user.uid,
        email: cred.user.email || email.trim(),
        name: cred.user.displayName || 'AquaPure Admin',
      });
      setSessionMode('firebase');
      localStorage.removeItem(DEMO_STORAGE_KEY);
      showToast('Signed in via Firebase Auth');
    } catch (err) {
      if (isDemoCreds || isDemoClick) {
        const demoUser = {
          uid: 'demo-admin',
          email: ADMIN_EMAIL,
          name: 'AquaPure Admin',
        };
        localStorage.setItem(DEMO_STORAGE_KEY, JSON.stringify(demoUser));
        setAdminUser(demoUser);
        setSessionMode('demo');
        showToast('Signed in to Demo Admin Console');
      } else {
        setAuthError(
          err?.code === 'auth/invalid-credential'
            ? 'Invalid email or password. Try admin@aquapure.com / admin123.'
            : err?.message || 'Unable to sign in. Please try again.',
        );
      }
    } finally {
      setAuthBusy(false);
    }
  };

  const handleSignOut = async () => {
    try {
      if (sessionMode === 'firebase') {
        await signOut(auth);
      }
    } catch {
      // Ignore signOut errors during cleanup
    }
    localStorage.removeItem(DEMO_STORAGE_KEY);
    setAdminUser(null);
    setSessionMode(null);
    setOrders([]);
    setDealers([]);
    setTickets([]);
    setProducts([]);
    setSyncError('');
  };

  const kpis = useMemo(() => {
    const totalRevenue = orders.reduce(
      (sum, o) => sum + Number(o.totalAmount || 0),
      0,
    );
    const placedOrders = orders.filter(
      (o) => !o.status || o.status === 'Placed',
    ).length;
    const dispatchedOrders = orders.filter(
      (o) => o.status === 'Dispatched',
    ).length;
    const approvedDealers = dealers.filter((d) =>
      Boolean(d.dealerApproved ?? d.isApproved),
    ).length;
    const pendingDealers = dealers.length - approvedDealers;
    const openTickets = tickets.filter(
      (t) => (t.status || '').toLowerCase() !== 'completed',
    ).length;

    return {
      totalRevenue,
      liveOrders: orders.length,
      placedOrders,
      dispatchedOrders,
      approvedDealers,
      pendingDealers,
      totalDealers: dealers.length,
      openTickets,
      totalTickets: tickets.length,
    };
  }, [orders, dealers, tickets]);

  const notifications = useMemo(() => {
    const items = [];

    orders.slice(0, 15).forEach((order) => {
      items.push({
        id: `order-${order.docId}`,
        type: 'order',
        targetTab: 'orders',
        title: `New Order • ${order.orderId || order.docId}`,
        subtitle: `${order.customerName || 'Customer'} · ${formatINR(order.totalAmount)} (${order.status || 'Placed'})`,
        timestamp: order.createdAt,
      });
    });

    dealers.forEach((dealer) => {
      const approved = Boolean(dealer.dealerApproved ?? dealer.isApproved);
      if (!approved) {
        items.push({
          id: `dealer-${dealer.docId}`,
          type: 'dealer',
          targetTab: 'dealers',
          title: 'Pending Dealer Approval',
          subtitle: `${dealer.name || dealer.email || 'Dealer'}${dealer.shopName ? ` · ${dealer.shopName}` : ''}`,
          timestamp: dealer.createdAt,
        });
      }
    });

    tickets.forEach((ticket) => {
      if ((ticket.status || '').toLowerCase() !== 'completed') {
        items.push({
          id: `ticket-${ticket.docId}`,
          type: 'service',
          targetTab: 'service',
          title: `Service Request • ${ticket.issueType || 'General'}`,
          subtitle: `${ticket.customerName || 'Customer'}${ticket.preferredDate ? ` · Slot: ${ticket.preferredDate}` : ''}`,
          timestamp: ticket.createdAt,
        });
      }
    });

    items.sort(
      (a, b) => toDate(b.timestamp).getTime() - toDate(a.timestamp).getTime(),
    );
    return items;
  }, [orders, dealers, tickets]);

  const persistReadIds = useCallback((nextIds) => {
    setReadNotifIds(nextIds);
    try {
      localStorage.setItem(READ_NOTIFS_KEY, JSON.stringify(nextIds));
    } catch {
      // Ignore storage quota errors
    }
  }, []);

  const handleSelectNotification = useCallback(
    (item) => {
      if (!readNotifIds.includes(item.id)) {
        persistReadIds([...readNotifIds, item.id]);
      }
      if (item.targetTab) {
        setActiveNav(item.targetTab);
      }
    },
    [readNotifIds, persistReadIds],
  );

  const handleMarkAllRead = useCallback(() => {
    const merged = Array.from(
      new Set([...readNotifIds, ...notifications.map((n) => n.id)]),
    );
    persistReadIds(merged);
    showToast('All notifications marked as read');
  }, [readNotifIds, notifications, persistReadIds, showToast]);

  // Product Catalog Handlers
  const openAddModal = () => {
    setModalMode('add');
    setEditingProduct(null);
    setModalOpen(true);
  };

  const openEditModal = (product) => {
    setModalMode('edit');
    setEditingProduct(product);
    setModalOpen(true);
  };

  const handleSaveProduct = async (payload) => {
    if (modalMode === 'edit' && editingProduct) {
      await updateDoc(doc(db, 'products', editingProduct.docId), {
        ...payload,
        updatedAt: serverTimestamp(),
      });
      showToast(`Updated "${payload.name}" in Firestore`);
      return;
    }

    const id = `aqua-${Date.now()}`;
    await setDoc(doc(db, 'products', id), {
      id,
      ...payload,
      minTds: 0,
      maxTds: 2000,
      stages: 'Multi-Stage Purification',
      capacityLiters: 12,
      warrantyMonths: 12,
      rating: 4.8,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    });
    showToast(`Added "${payload.name}" to catalog`);
  };

  const handleDeleteProduct = async (product) => {
    try {
      await deleteDoc(doc(db, 'products', product.docId));
      showToast(`Deleted "${product.name}"`);
    } catch (err) {
      showToast(err?.message || 'Failed to delete product', 'error');
    }
  };

  // Orders Handler
  const handleOrderStatusChange = async (order, nextStatus) => {
    try {
      await updateDoc(doc(db, 'orders', order.docId), {
        status: nextStatus,
        updatedAt: serverTimestamp(),
      });
      showToast(`Order ${order.orderId || order.docId} → ${nextStatus}`);
    } catch (err) {
      showToast(err?.message || 'Failed to update order status', 'error');
    }
  };

  // Dealer Approval Handler
  const handleToggleDealerApproval = async (dealer, approve) => {
    try {
      await updateDoc(doc(db, 'users', dealer.docId), {
        dealerApproved: approve,
        isApproved: approve,
      });
      showToast(
        `${dealer.name || dealer.email} ${
          approve ? 'approved for wholesale pricing' : 'approval revoked'
        }`,
      );
    } catch (err) {
      showToast(err?.message || 'Failed to update dealer status', 'error');
    }
  };

  // Service Ticket Handler
  const handleCompleteTicket = async (ticket) => {
    try {
      await updateDoc(doc(db, 'service_bookings', ticket.docId), {
        status: 'Completed',
        completedAt: serverTimestamp(),
      });
      showToast(`Ticket ${ticket.bookingId || ticket.docId} marked Completed`);
    } catch (err) {
      showToast(err?.message || 'Failed to complete service ticket', 'error');
    }
  };

  if (!authReady) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-[#F8FAFC]">
        <div className="h-8 w-8 animate-spin rounded-full border-2 border-[#2563EB] border-t-transparent" />
      </div>
    );
  }

  if (!adminUser) {
    return (
      <LoginScreen onLogin={handleLogin} error={authError} busy={authBusy} />
    );
  }

  return (
    <div className="flex min-h-screen bg-[#F8FAFC] text-slate-900">
      <Sidebar
        activeNav={activeNav}
        onSelect={setActiveNav}
        mobileOpen={mobileMenuOpen}
        onCloseMobile={() => setMobileMenuOpen(false)}
        counts={{
          orders: kpis.liveOrders,
          pendingDealers: kpis.pendingDealers,
          openTickets: kpis.openTickets,
          products: products.length,
        }}
        adminUser={adminUser}
        onSignOut={handleSignOut}
      />

      <div className="flex min-w-0 flex-1 flex-col">
        <TopBar
          activeNav={activeNav}
          search={search}
          onSearchChange={setSearch}
          onOpenMobileMenu={() => setMobileMenuOpen(true)}
          onAddProduct={openAddModal}
          notifications={notifications}
          readIds={readNotifIds}
          onSelectNotification={handleSelectNotification}
          onMarkAllRead={handleMarkAllRead}
          sessionMode={sessionMode}
        />

        <main className="mx-auto w-full max-w-[1440px] flex-1 space-y-6 p-4 sm:p-6 lg:p-8">
          {syncError && (
            <div className="flex items-start gap-2.5 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-xs font-medium text-amber-800">
              <AlertCircle className="mt-0.5 h-4 w-4 shrink-0 text-amber-600" />
              <span>{syncError}</span>
            </div>
          )}

          {(activeNav === 'overview' || activeNav === 'orders') && (
            <KpiCards kpis={kpis} />
          )}

          {activeNav === 'overview' && (
            <div className="space-y-6">
              <OrdersModule
                orders={orders}
                search={search}
                onStatusChange={handleOrderStatusChange}
                compact
              />
              <div className="grid grid-cols-1 gap-6 xl:grid-cols-2">
                <DealersModule
                  dealers={dealers}
                  search={search}
                  onToggleApproval={handleToggleDealerApproval}
                />
                <ServiceDeskModule
                  tickets={tickets}
                  search={search}
                  onCompleteTicket={handleCompleteTicket}
                />
              </div>
              <ProductCatalogModule
                products={products}
                globalSearch={search}
                onAddProduct={openAddModal}
                onEditProduct={openEditModal}
                onDeleteProduct={handleDeleteProduct}
              />
            </div>
          )}

          {activeNav === 'catalog' && (
            <ProductCatalogModule
              products={products}
              globalSearch={search}
              onAddProduct={openAddModal}
              onEditProduct={openEditModal}
              onDeleteProduct={handleDeleteProduct}
            />
          )}

          {activeNav === 'orders' && (
            <OrdersModule
              orders={orders}
              search={search}
              onStatusChange={handleOrderStatusChange}
            />
          )}

          {activeNav === 'dealers' && (
            <DealersModule
              dealers={dealers}
              search={search}
              onToggleApproval={handleToggleDealerApproval}
            />
          )}

          {activeNav === 'service' && (
            <ServiceDeskModule
              tickets={tickets}
              search={search}
              onCompleteTicket={handleCompleteTicket}
            />
          )}
        </main>
      </div>

      <ProductModal
        open={modalOpen}
        mode={modalMode}
        initialProduct={editingProduct}
        onClose={() => setModalOpen(false)}
        onSave={handleSaveProduct}
      />

      <Toast toast={toast} onDismiss={() => setToast(null)} />
    </div>
  );
}
