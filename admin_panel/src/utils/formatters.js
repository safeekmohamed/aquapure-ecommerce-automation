export const PRODUCT_CATEGORIES = [
  'Purifiers',
  'Copper RO',
  'Dispensers',
  'Pumps',
  'Filters & Spares',
];

export const ORDER_STATUS_OPTIONS = ['Placed', 'Dispatched', 'Delivered'];

export const formatINR = (value) =>
  new Intl.NumberFormat('en-IN', {
    style: 'currency',
    currency: 'INR',
    maximumFractionDigits: 0,
  }).format(Number(value || 0));

export const toDate = (ts) => {
  if (!ts) return new Date(0);
  if (typeof ts.toDate === 'function') return ts.toDate();
  if (typeof ts.seconds === 'number') return new Date(ts.seconds * 1000);
  const parsed = new Date(ts);
  return Number.isNaN(parsed.getTime()) ? new Date(0) : parsed;
};

export const formatDateTime = (ts) => {
  const date = toDate(ts);
  if (date.getTime() === 0) return '—';
  return date.toLocaleString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
};

export const formatShortDate = (ts) => {
  const date = toDate(ts);
  if (date.getTime() === 0) return '—';
  return date.toLocaleString('en-IN', {
    day: '2-digit',
    month: 'short',
    hour: '2-digit',
    minute: '2-digit',
  });
};

/**
 * Maps legacy/mobile Firestore category labels into the 5 canonical
 * Admin Panel categories so filters work uniformly across all products.
 */
export const normalizeCategory = (raw = '') => {
  const value = String(raw).trim().toLowerCase();
  if (value.includes('copper')) return 'Copper RO';
  if (value.includes('dispenser') || value.includes('cooler')) return 'Dispensers';
  if (value.includes('pump')) return 'Pumps';
  if (
    value.includes('filter') ||
    value.includes('spare') ||
    value.includes('membrane') ||
    value.includes('kit')
  ) {
    return 'Filters & Spares';
  }
  return 'Purifiers';
};

export const specsToText = (specs) => {
  if (Array.isArray(specs)) return specs.join('\n');
  if (typeof specs === 'string') return specs;
  return '';
};

export const parseSpecsText = (text) =>
  String(text || '')
    .split(/[\n,]+/)
    .map((item) => item.trim())
    .filter(Boolean);
