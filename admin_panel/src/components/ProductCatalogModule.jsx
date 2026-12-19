import { useMemo, useState } from 'react';
import {
  AlertTriangle,
  Image as ImageIcon,
  LayoutGrid,
  List,
  Pencil,
  Plus,
  Search,
  Trash2,
} from 'lucide-react';
import {
  PRODUCT_CATEGORIES,
  formatINR,
  normalizeCategory,
} from '../utils/formatters';

export default function ProductCatalogModule({
  products,
  globalSearch,
  onAddProduct,
  onEditProduct,
  onDeleteProduct,
}) {
  const [selectedCategory, setSelectedCategory] = useState('All');
  const [localSearch, setLocalSearch] = useState('');
  const [viewMode, setViewMode] = useState('grid'); // 'grid' | 'table'
  const [deleteTarget, setDeleteTarget] = useState(null);
  const [deleting, setDeleting] = useState(false);

  const combinedQuery = (localSearch || globalSearch || '').trim().toLowerCase();

  const categoryCounts = useMemo(() => {
    const counts = { All: products.length };
    PRODUCT_CATEGORIES.forEach((cat) => {
      counts[cat] = 0;
    });
    products.forEach((p) => {
      const normalized = normalizeCategory(p.category);
      counts[normalized] = (counts[normalized] || 0) + 1;
    });
    return counts;
  }, [products]);

  const filteredProducts = useMemo(() => {
    return products.filter((p) => {
      const normCat = normalizeCategory(p.category);
      const matchesCat =
        selectedCategory === 'All' || normCat === selectedCategory;
      if (!matchesCat) return false;
      if (!combinedQuery) return true;
      const haystack = [
        p.name,
        p.brand,
        p.category,
        normCat,
        p.description,
        Array.isArray(p.specs) ? p.specs.join(' ') : '',
      ]
        .join(' ')
        .toLowerCase();
      return haystack.includes(combinedQuery);
    });
  }, [products, selectedCategory, combinedQuery]);

  const confirmDelete = async () => {
    if (!deleteTarget) return;
    setDeleting(true);
    try {
      await onDeleteProduct(deleteTarget);
      setDeleteTarget(null);
    } finally {
      setDeleting(false);
    }
  };

  return (
    <section className="space-y-4">
      {/* Header Toolbar */}
      <div className="flex flex-col justify-between gap-4 rounded-xl border border-[#E2E8F0] bg-white p-5 shadow-card sm:flex-row sm:items-center">
        <div>
          <h2 className="text-base font-bold tracking-tight text-slate-900">
            Product Catalog Manager
          </h2>
          <p className="mt-0.5 text-xs text-slate-500">
            {products.length} live product{products.length === 1 ? '' : 's'} in
            Firestore · Direct browser uploads to Cloudinary CDN
          </p>
        </div>

        <button
          type="button"
          onClick={onAddProduct}
          className="inline-flex shrink-0 items-center justify-center gap-2 rounded-lg bg-[#2563EB] px-4 py-2.5 text-sm font-semibold text-white shadow-sm transition hover:bg-blue-700"
        >
          <Plus className="h-4 w-4" />
          + Add New Product
        </button>
      </div>

      {/* Filters & Search Bar */}
      <div className="flex flex-col gap-3 rounded-xl border border-[#E2E8F0] bg-white p-4 shadow-card lg:flex-row lg:items-center lg:justify-between">
        {/* Category Pills */}
        <div className="flex flex-wrap items-center gap-1.5">
          {['All', ...PRODUCT_CATEGORIES].map((cat) => {
            const active = selectedCategory === cat;
            return (
              <button
                key={cat}
                type="button"
                onClick={() => setSelectedCategory(cat)}
                className={`inline-flex items-center gap-1.5 rounded-lg px-3 py-1.5 text-xs font-medium transition ${
                  active
                    ? 'bg-[#0F172A] text-white shadow-sm'
                    : 'bg-[#F8FAFC] text-slate-600 ring-1 ring-[#E2E8F0] hover:bg-slate-100 hover:text-slate-900'
                }`}
              >
                <span>{cat}</span>
                <span
                  className={`rounded-full px-1.5 py-0.5 text-[10px] font-semibold tabular-nums ${
                    active ? 'bg-white/20 text-white' : 'bg-slate-200/80 text-slate-600'
                  }`}
                >
                  {categoryCounts[cat] || 0}
                </span>
              </button>
            );
          })}
        </div>

        {/* Search + View Toggle */}
        <div className="flex items-center gap-2">
          <div className="relative flex-1 lg:w-60">
            <Search className="pointer-events-none absolute left-3 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-slate-400" />
            <input
              type="text"
              value={localSearch}
              onChange={(e) => setLocalSearch(e.target.value)}
              placeholder="Filter catalog..."
              className="w-full rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] py-1.5 pl-8 pr-3 text-xs text-slate-900 outline-none transition placeholder:text-slate-400 focus:border-[#2563EB] focus:bg-white focus:ring-2 focus:ring-[#2563EB]/15"
            />
          </div>
          <div className="inline-flex rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] p-0.5">
            <button
              type="button"
              onClick={() => setViewMode('grid')}
              aria-label="Grid view"
              className={`rounded-md p-1.5 transition ${
                viewMode === 'grid'
                  ? 'bg-white text-[#2563EB] shadow-sm'
                  : 'text-slate-400 hover:text-slate-700'
              }`}
            >
              <LayoutGrid className="h-3.5 w-3.5" />
            </button>
            <button
              type="button"
              onClick={() => setViewMode('table')}
              aria-label="Table view"
              className={`rounded-md p-1.5 transition ${
                viewMode === 'table'
                  ? 'bg-white text-[#2563EB] shadow-sm'
                  : 'text-slate-400 hover:text-slate-700'
              }`}
            >
              <List className="h-3.5 w-3.5" />
            </button>
          </div>
        </div>
      </div>

      {/* Empty State */}
      {filteredProducts.length === 0 ? (
        <div className="rounded-xl border border-dashed border-slate-300 bg-white px-6 py-16 text-center">
          <div className="mx-auto flex h-12 w-12 items-center justify-center rounded-xl bg-slate-100 text-slate-400">
            <ImageIcon className="h-6 w-6" />
          </div>
          <h3 className="mt-3 text-sm font-semibold text-slate-900">
            No matching products
          </h3>
          <p className="mt-1 text-xs text-slate-500">
            Try clearing filters or add a new product with a Cloudinary image.
          </p>
          <button
            type="button"
            onClick={onAddProduct}
            className="mt-4 inline-flex items-center gap-1.5 rounded-lg bg-[#2563EB] px-3.5 py-2 text-xs font-semibold text-white transition hover:bg-blue-700"
          >
            <Plus className="h-3.5 w-3.5" />
            Add New Product
          </button>
        </div>
      ) : viewMode === 'grid' ? (
        /* Grid Cards View */
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
          {filteredProducts.map((product) => {
            const normCat = normalizeCategory(product.category);
            const mrp = Number(product.mrp || 0);
            const retail = Number(product.retailPrice || 0);
            const wholesale = Number(
              product.wholesalePrice || Math.round(retail * 0.7),
            );
            return (
              <article
                key={product.docId}
                className="group flex flex-col overflow-hidden rounded-xl border border-[#E2E8F0] bg-white shadow-card transition hover:border-slate-300 hover:shadow-elevated"
              >
                {/* Image Header */}
                <div className="relative flex h-44 items-center justify-center overflow-hidden border-b border-slate-100 bg-[#F8FAFC] p-3">
                  {product.imageUrl ? (
                    <img
                      src={product.imageUrl}
                      alt={product.name}
                      className="h-full w-full object-contain transition duration-300 group-hover:scale-105"
                      loading="lazy"
                    />
                  ) : (
                    <div className="flex flex-col items-center gap-1 text-slate-400">
                      <ImageIcon className="h-8 w-8" />
                      <span className="text-[11px] font-medium">No Photo</span>
                    </div>
                  )}

                  <span className="absolute left-3 top-3 rounded-md bg-white/95 px-2 py-0.5 text-[10px] font-semibold text-slate-700 shadow-sm ring-1 ring-slate-200/80">
                    {normCat}
                  </span>

                  <span
                    className={`absolute right-3 top-3 rounded-md px-2 py-0.5 text-[10px] font-semibold tabular-nums ${
                      Number(product.stock ?? 0) > 5
                        ? 'bg-emerald-50 text-emerald-700 ring-1 ring-emerald-200/80'
                        : 'bg-rose-50 text-rose-700 ring-1 ring-rose-200/80'
                    }`}
                  >
                    {product.stock ?? 0} in stock
                  </span>
                </div>

                {/* Body */}
                <div className="flex flex-1 flex-col p-4">
                  <div className="text-[11px] font-medium text-slate-400">
                    {product.brand || 'AquaPure'}
                  </div>
                  <h3 className="mt-0.5 line-clamp-2 text-sm font-bold leading-snug text-slate-900">
                    {product.name}
                  </h3>

                  <div className="mt-3 grid grid-cols-2 gap-2 rounded-lg border border-slate-100 bg-[#F8FAFC] p-2.5 text-xs">
                    <div>
                      <div className="text-[10px] font-medium text-slate-500">
                        Retail Price
                      </div>
                      <div className="font-bold tabular-nums text-slate-900">
                        {formatINR(retail)}
                      </div>
                      {mrp > retail && (
                        <div className="text-[10px] tabular-nums text-slate-400 line-through">
                          MRP {formatINR(mrp)}
                        </div>
                      )}
                    </div>
                    <div className="border-l border-slate-200/80 pl-2.5">
                      <div className="text-[10px] font-medium text-slate-500">
                        Dealer Price
                      </div>
                      <div className="font-bold tabular-nums text-emerald-700">
                        {formatINR(wholesale)}
                      </div>
                      {retail > 0 && (
                        <div className="text-[10px] font-semibold text-emerald-600">
                          -{Math.round(((retail - wholesale) / retail) * 100)}%
                        </div>
                      )}
                    </div>
                  </div>

                  {/* Actions */}
                  <div className="mt-auto flex items-center gap-2 pt-3.5">
                    <button
                      type="button"
                      onClick={() => onEditProduct(product)}
                      className="inline-flex flex-1 items-center justify-center gap-1.5 rounded-lg border border-[#E2E8F0] bg-white px-2.5 py-2 text-xs font-semibold text-slate-700 transition hover:border-blue-300 hover:bg-blue-50 hover:text-[#2563EB]"
                    >
                      <Pencil className="h-3.5 w-3.5" />
                      Edit / Change Photo
                    </button>
                    <button
                      type="button"
                      onClick={() => setDeleteTarget(product)}
                      title="Delete product"
                      aria-label={`Delete ${product.name}`}
                      className="inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-lg border border-[#E2E8F0] bg-white text-slate-500 transition hover:border-rose-200 hover:bg-rose-50 hover:text-rose-600"
                    >
                      <Trash2 className="h-3.5 w-3.5" />
                    </button>
                  </div>
                </div>
              </article>
            );
          })}
        </div>
      ) : (
        /* Table View */
        <div className="overflow-hidden rounded-xl border border-[#E2E8F0] bg-white shadow-card">
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-[#E2E8F0] text-left text-sm">
              <thead className="bg-[#F8FAFC] text-[11px] font-semibold uppercase tracking-wider text-slate-500">
                <tr>
                  <th className="px-5 py-3">Product</th>
                  <th className="px-5 py-3">Category</th>
                  <th className="px-5 py-3">MRP</th>
                  <th className="px-5 py-3">Retail</th>
                  <th className="px-5 py-3">Dealer</th>
                  <th className="px-5 py-3">Stock</th>
                  <th className="px-5 py-3 text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {filteredProducts.map((product) => {
                  const retail = Number(product.retailPrice || 0);
                  const wholesale = Number(
                    product.wholesalePrice || Math.round(retail * 0.7),
                  );
                  return (
                    <tr
                      key={product.docId}
                      className="transition hover:bg-slate-50/70"
                    >
                      <td className="px-5 py-3">
                        <div className="flex items-center gap-3">
                          <div className="flex h-11 w-11 shrink-0 items-center justify-center overflow-hidden rounded-lg border border-[#E2E8F0] bg-[#F8FAFC]">
                            {product.imageUrl ? (
                              <img
                                src={product.imageUrl}
                                alt={product.name}
                                className="h-full w-full object-contain p-0.5"
                                loading="lazy"
                              />
                            ) : (
                              <ImageIcon className="h-4 w-4 text-slate-400" />
                            )}
                          </div>
                          <div className="min-w-0">
                            <div className="truncate font-semibold text-slate-900">
                              {product.name}
                            </div>
                            <div className="text-xs text-slate-400">
                              {product.brand || 'AquaPure'}
                            </div>
                          </div>
                        </div>
                      </td>
                      <td className="whitespace-nowrap px-5 py-3">
                        <span className="rounded-md bg-slate-100 px-2 py-0.5 text-xs font-medium text-slate-700">
                          {normalizeCategory(product.category)}
                        </span>
                      </td>
                      <td className="whitespace-nowrap px-5 py-3 text-xs tabular-nums text-slate-500">
                        {product.mrp ? formatINR(product.mrp) : '—'}
                      </td>
                      <td className="whitespace-nowrap px-5 py-3 font-semibold tabular-nums text-slate-900">
                        {formatINR(retail)}
                      </td>
                      <td className="whitespace-nowrap px-5 py-3 font-semibold tabular-nums text-emerald-700">
                        {formatINR(wholesale)}
                      </td>
                      <td className="whitespace-nowrap px-5 py-3 text-xs font-semibold tabular-nums text-slate-700">
                        {product.stock ?? 0}
                      </td>
                      <td className="whitespace-nowrap px-5 py-3 text-right">
                        <div className="inline-flex items-center gap-1.5">
                          <button
                            type="button"
                            onClick={() => onEditProduct(product)}
                            className="inline-flex items-center gap-1 rounded-lg border border-[#E2E8F0] bg-white px-2.5 py-1.5 text-xs font-semibold text-slate-700 transition hover:border-blue-300 hover:bg-blue-50 hover:text-[#2563EB]"
                          >
                            <Pencil className="h-3 w-3" />
                            Edit / Photo
                          </button>
                          <button
                            type="button"
                            onClick={() => setDeleteTarget(product)}
                            className="inline-flex items-center gap-1 rounded-lg border border-[#E2E8F0] bg-white px-2 py-1.5 text-xs font-semibold text-slate-500 transition hover:border-rose-200 hover:bg-rose-50 hover:text-rose-600"
                          >
                            <Trash2 className="h-3 w-3" />
                            Delete
                          </button>
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Delete Confirmation Modal */}
      {deleteTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
          <div
            className="fixed inset-0 bg-slate-950/60 backdrop-blur-[2px]"
            onClick={() => !deleting && setDeleteTarget(null)}
          />
          <div className="relative z-10 w-full max-w-sm rounded-2xl border border-[#E2E8F0] bg-white p-6 shadow-2xl">
            <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-rose-50 text-rose-600">
              <AlertTriangle className="h-5 w-5" />
            </div>
            <h3 className="mt-4 text-base font-bold text-slate-900">
              Delete product?
            </h3>
            <p className="mt-1.5 text-xs leading-relaxed text-slate-500">
              <span className="font-semibold text-slate-800">
                {deleteTarget.name}
              </span>{' '}
              will be permanently removed from Firestore and will disappear from
              the mobile app catalog immediately.
            </p>
            <div className="mt-5 flex items-center justify-end gap-2">
              <button
                type="button"
                disabled={deleting}
                onClick={() => setDeleteTarget(null)}
                className="rounded-lg border border-[#E2E8F0] bg-white px-3.5 py-2 text-xs font-semibold text-slate-700 transition hover:bg-slate-50"
              >
                Cancel
              </button>
              <button
                type="button"
                disabled={deleting}
                onClick={confirmDelete}
                className="rounded-lg bg-rose-600 px-3.5 py-2 text-xs font-semibold text-white transition hover:bg-rose-700 disabled:opacity-60"
              >
                {deleting ? 'Deleting...' : 'Delete Product'}
              </button>
            </div>
          </div>
        </div>
      )}
    </section>
  );
}
