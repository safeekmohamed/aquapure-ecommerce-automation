import { useEffect, useRef, useState } from 'react';
import {
  CheckCircle2,
  Image as ImageIcon,
  Loader2,
  Save,
  UploadCloud,
  X,
} from 'lucide-react';
import {
  CLOUDINARY_FOLDER,
  uploadImageToCloudinary,
} from '../utils/cloudinary';
import {
  PRODUCT_CATEGORIES,
  formatINR,
  normalizeCategory,
  parseSpecsText,
  specsToText,
} from '../utils/formatters';

const DEFAULT_FORM = {
  name: '',
  brand: 'AquaPure',
  category: 'Purifiers',
  description: '',
  specsText: '',
  mrp: '',
  retailPrice: '',
  wholesalePrice: '',
  stock: '25',
  imageUrl: '',
};

export default function ProductModal({
  open,
  mode, // 'add' | 'edit'
  initialProduct,
  onClose,
  onSave,
}) {
  const fileInputRef = useRef(null);
  const [form, setForm] = useState(DEFAULT_FORM);
  const [wholesaleTouched, setWholesaleTouched] = useState(false);
  const [mrpTouched, setMrpTouched] = useState(false);
  const [uploading, setUploading] = useState(false);
  const [uploadProgress, setUploadProgress] = useState(0);
  const [uploadError, setUploadError] = useState('');
  const [localPreview, setLocalPreview] = useState('');
  const [dragActive, setDragActive] = useState(false);
  const [saving, setSaving] = useState(false);
  const [formError, setFormError] = useState('');

  useEffect(() => {
    if (!open) return;
    setUploadError('');
    setFormError('');
    setUploading(false);
    setUploadProgress(0);
    setLocalPreview('');
    setDragActive(false);

    if (mode === 'edit' && initialProduct) {
      const retail = Number(initialProduct.retailPrice || 0);
      const mrp = Number(
        initialProduct.mrp || Math.round(retail * 1.25) || 0,
      );
      const wholesale = Number(
        initialProduct.wholesalePrice || Math.round(retail * 0.7) || 0,
      );
      setForm({
        name: initialProduct.name || '',
        brand: initialProduct.brand || 'AquaPure',
        category: normalizeCategory(initialProduct.category),
        description: initialProduct.description || '',
        specsText: specsToText(initialProduct.specs),
        mrp: mrp > 0 ? String(mrp) : '',
        retailPrice: retail > 0 ? String(retail) : '',
        wholesalePrice: wholesale > 0 ? String(wholesale) : '',
        stock: String(initialProduct.stock ?? 25),
        imageUrl: initialProduct.imageUrl || '',
      });
      setWholesaleTouched(true);
      setMrpTouched(true);
    } else {
      setForm(DEFAULT_FORM);
      setWholesaleTouched(false);
      setMrpTouched(false);
    }
  }, [open, mode, initialProduct]);

  useEffect(() => {
    return () => {
      if (localPreview) URL.revokeObjectURL(localPreview);
    };
  }, [localPreview]);

  if (!open) return null;

  const updateField = (key, value) => {
    setForm((prev) => ({ ...prev, [key]: value }));
  };

  const handleRetailChange = (value) => {
    const numeric = Number(value);
    setForm((prev) => {
      const next = { ...prev, retailPrice: value };
      if (!Number.isNaN(numeric) && numeric > 0) {
        if (!wholesaleTouched) {
          next.wholesalePrice = String(Math.round(numeric * 0.7));
        }
        if (!mrpTouched) {
          next.mrp = String(Math.round(numeric * 1.25));
        }
      }
      return next;
    });
  };

  const handleFileUpload = async (file) => {
    if (!file) return;
    setUploadError('');
    setUploading(true);
    setUploadProgress(5);

    const previewUrl = URL.createObjectURL(file);
    setLocalPreview((prev) => {
      if (prev) URL.revokeObjectURL(prev);
      return previewUrl;
    });

    try {
      const secureUrl = await uploadImageToCloudinary(file, (pct) => {
        setUploadProgress(pct);
      });
      setForm((prev) => ({ ...prev, imageUrl: secureUrl }));
      setUploadProgress(100);
    } catch (err) {
      setUploadError(err.message || 'Image upload failed. Please try again.');
      setLocalPreview((prev) => {
        if (prev) URL.revokeObjectURL(prev);
        return '';
      });
    } finally {
      setUploading(false);
    }
  };

  const handleFileInputChange = (e) => {
    const file = e.target.files?.[0];
    if (file) handleFileUpload(file);
    e.target.value = '';
  };

  const handleDrop = (e) => {
    e.preventDefault();
    setDragActive(false);
    const file = e.dataTransfer.files?.[0];
    if (file) handleFileUpload(file);
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setFormError('');

    if (uploading) {
      setFormError('Please wait for the Cloudinary image upload to finish.');
      return;
    }

    const name = form.name.trim();
    const retailPrice = Number(form.retailPrice);
    const mrp = Number(form.mrp || retailPrice);
    const wholesalePrice = Number(
      form.wholesalePrice || Math.round(retailPrice * 0.7),
    );
    const stock = Math.max(0, Number.parseInt(form.stock, 10) || 0);

    if (!name) {
      setFormError('Product Name is required.');
      return;
    }
    if (!retailPrice || retailPrice <= 0) {
      setFormError('Please enter a valid Customer Retail Price (₹).');
      return;
    }
    if (wholesalePrice < 0 || wholesalePrice > retailPrice) {
      setFormError(
        'Dealer Wholesale Price must be between ₹0 and the Retail Price.',
      );
      return;
    }

    setSaving(true);
    try {
      await onSave({
        name,
        brand: form.brand.trim() || 'AquaPure',
        category: form.category,
        description: form.description.trim(),
        specs: parseSpecsText(form.specsText),
        mrp: mrp > 0 ? mrp : retailPrice,
        retailPrice,
        wholesalePrice,
        stock,
        imageUrl: form.imageUrl.trim(),
      });
      onClose();
    } catch (err) {
      setFormError(err.message || 'Failed to save product to Firestore.');
    } finally {
      setSaving(false);
    }
  };

  const previewSrc = form.imageUrl || localPreview;
  const retailNum = Number(form.retailPrice || 0);
  const wholesaleNum = Number(form.wholesalePrice || 0);
  const dealerDiscountPct =
    retailNum > 0 && wholesaleNum >= 0 && wholesaleNum <= retailNum
      ? Math.round(((retailNum - wholesaleNum) / retailNum) * 100)
      : 0;

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-3 sm:p-6">
      <div
        className="fixed inset-0 bg-slate-950/60 backdrop-blur-[2px]"
        onClick={() => {
          if (!saving && !uploading) onClose();
        }}
      />

      <div className="relative z-10 flex max-h-[92vh] w-full max-w-3xl flex-col overflow-hidden rounded-2xl border border-[#E2E8F0] bg-white shadow-2xl">
        {/* Modal Header */}
        <div className="flex shrink-0 items-center justify-between border-b border-[#E2E8F0] px-6 py-4">
          <div>
            <h2 className="text-lg font-bold tracking-tight text-slate-900">
              {mode === 'edit' ? 'Edit Product & Photo' : 'Add New Product'}
            </h2>
            <p className="text-xs text-slate-500">
              Changes sync immediately to Firestore and the AquaPure Mobile App.
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            disabled={saving || uploading}
            aria-label="Close modal"
            className="rounded-lg p-1.5 text-slate-400 transition hover:bg-slate-100 hover:text-slate-700 disabled:opacity-40"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        {/* Scrollable Form Body */}
        <form
          onSubmit={handleSubmit}
          className="flex flex-1 flex-col overflow-hidden"
        >
          <div className="flex-1 space-y-5 overflow-y-auto px-6 py-5">
            {formError && (
              <div className="rounded-xl border border-rose-200 bg-rose-50 px-4 py-2.5 text-xs font-medium text-rose-700">
                {formError}
              </div>
            )}

            {/* Direct Browser-to-Cloudinary Image Uploader */}
            <div>
              <div className="mb-2 flex items-center justify-between">
                <label className="text-xs font-semibold text-slate-700">
                  Product Image (Direct Cloudinary Upload)
                </label>
                <span className="font-mono text-[10px] text-slate-400">
                  folder: {CLOUDINARY_FOLDER}
                </span>
              </div>

              <div
                onDragOver={(e) => {
                  e.preventDefault();
                  setDragActive(true);
                }}
                onDragLeave={() => setDragActive(false)}
                onDrop={handleDrop}
                className={`flex flex-col gap-4 rounded-xl border-2 border-dashed p-4 transition sm:flex-row sm:items-center ${
                  dragActive
                    ? 'border-[#2563EB] bg-blue-50/70'
                    : 'border-slate-200 bg-[#F8FAFC]'
                }`}
              >
                {/* Live Preview Box */}
                <div className="relative flex h-28 w-28 shrink-0 items-center justify-center overflow-hidden rounded-xl border border-[#E2E8F0] bg-white">
                  {previewSrc ? (
                    <img
                      src={previewSrc}
                      alt={form.name || 'Product preview'}
                      className="h-full w-full object-contain p-1.5"
                    />
                  ) : (
                    <div className="flex flex-col items-center gap-1 text-slate-400">
                      <ImageIcon className="h-6 w-6" />
                      <span className="text-[10px] font-medium">No Image</span>
                    </div>
                  )}

                  {uploading && (
                    <div className="absolute inset-0 flex flex-col items-center justify-center gap-1 bg-slate-900/65 text-white">
                      <Loader2 className="h-5 w-5 animate-spin" />
                      <span className="text-[11px] font-bold tabular-nums">
                        {uploadProgress}%
                      </span>
                    </div>
                  )}
                </div>

                {/* Upload Controls */}
                <div className="min-w-0 flex-1 space-y-2.5">
                  <div className="flex flex-wrap items-center gap-2">
                    <input
                      ref={fileInputRef}
                      type="file"
                      accept="image/*"
                      onChange={handleFileInputChange}
                      className="hidden"
                    />
                    <button
                      type="button"
                      disabled={uploading}
                      onClick={() => fileInputRef.current?.click()}
                      className="inline-flex items-center gap-1.5 rounded-lg bg-[#2563EB] px-3.5 py-2 text-xs font-semibold text-white shadow-sm transition hover:bg-blue-700 disabled:cursor-not-allowed disabled:opacity-60"
                    >
                      {uploading ? (
                        <>
                          <Loader2 className="h-3.5 w-3.5 animate-spin" />
                          Uploading...
                        </>
                      ) : (
                        <>
                          <UploadCloud className="h-3.5 w-3.5" />
                          {form.imageUrl ? 'Change Photo' : 'Upload Photo'}
                        </>
                      )}
                    </button>

                    {form.imageUrl && !uploading && (
                      <button
                        type="button"
                        onClick={() => {
                          setForm((prev) => ({ ...prev, imageUrl: '' }));
                          setLocalPreview('');
                          setUploadProgress(0);
                        }}
                        className="rounded-lg border border-[#E2E8F0] bg-white px-3 py-2 text-xs font-medium text-slate-600 transition hover:bg-slate-50 hover:text-rose-600"
                      >
                        Remove
                      </button>
                    )}
                  </div>

                  {uploading && (
                    <div className="space-y-1">
                      <div className="h-1.5 w-full overflow-hidden rounded-full bg-slate-200">
                        <div
                          className="h-full rounded-full bg-[#2563EB] transition-all duration-200"
                          style={{ width: `${uploadProgress}%` }}
                        />
                      </div>
                      <p className="text-[11px] font-medium text-[#2563EB]">
                        Uploading directly to Cloudinary... {uploadProgress}%
                      </p>
                    </div>
                  )}

                  {!uploading && form.imageUrl && (
                    <div className="flex items-start gap-1.5 text-[11px] text-emerald-700">
                      <CheckCircle2 className="mt-0.5 h-3.5 w-3.5 shrink-0 text-emerald-600" />
                      <span className="break-all font-mono">
                        {form.imageUrl}
                      </span>
                    </div>
                  )}

                  {!uploading && !form.imageUrl && !uploadError && (
                    <p className="text-[11px] text-slate-500">
                      Drag &amp; drop or select JPG, PNG, WebP (max 10 MB). Only
                      the hosted Cloudinary <code className="font-mono">secure_url</code> is
                      saved to Firestore.
                    </p>
                  )}

                  {uploadError && (
                    <p className="text-[11px] font-medium text-rose-600">
                      {uploadError}
                    </p>
                  )}
                </div>
              </div>
            </div>

            {/* Product Details Grid */}
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
              <div className="sm:col-span-2">
                <label className="mb-1.5 block text-xs font-semibold text-slate-700">
                  Product Name <span className="text-rose-500">*</span>
                </label>
                <input
                  type="text"
                  value={form.name}
                  onChange={(e) => updateField('name', e.target.value)}
                  placeholder="e.g. AquaPure Grand+ RO+UV+Copper"
                  required
                  className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm text-slate-900 outline-none transition focus:border-[#2563EB] focus:ring-2 focus:ring-[#2563EB]/15"
                />
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-semibold text-slate-700">
                  Brand
                </label>
                <input
                  type="text"
                  value={form.brand}
                  onChange={(e) => updateField('brand', e.target.value)}
                  placeholder="AquaPure"
                  className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm text-slate-900 outline-none transition focus:border-[#2563EB] focus:ring-2 focus:ring-[#2563EB]/15"
                />
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-semibold text-slate-700">
                  Category <span className="text-rose-500">*</span>
                </label>
                <select
                  value={form.category}
                  onChange={(e) => updateField('category', e.target.value)}
                  className="w-full rounded-lg border border-[#E2E8F0] bg-white px-3 py-2 text-sm text-slate-900 outline-none transition focus:border-[#2563EB] focus:ring-2 focus:ring-[#2563EB]/15"
                >
                  {PRODUCT_CATEGORIES.map((cat) => (
                    <option key={cat} value={cat}>
                      {cat}
                    </option>
                  ))}
                </select>
              </div>
            </div>

            {/* Pricing Grid */}
            <div className="rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-4">
              <div className="mb-3 flex items-center justify-between">
                <span className="text-xs font-semibold text-slate-700">
                  Pricing &amp; Inventory
                </span>
                {retailNum > 0 && (
                  <span className="rounded-full bg-emerald-50 px-2.5 py-0.5 text-[11px] font-semibold text-emerald-700 ring-1 ring-emerald-200/70">
                    Dealer Margin: {dealerDiscountPct}% off ({formatINR(wholesaleNum)})
                  </span>
                )}
              </div>

              <div className="grid grid-cols-1 gap-3 sm:grid-cols-4">
                <div>
                  <label className="mb-1 block text-[11px] font-semibold text-slate-600">
                    MRP (₹)
                  </label>
                  <input
                    type="number"
                    min="0"
                    value={form.mrp}
                    onChange={(e) => {
                      setMrpTouched(true);
                      updateField('mrp', e.target.value);
                    }}
                    placeholder="22990"
                    className="w-full rounded-lg border border-[#E2E8F0] bg-white px-3 py-2 text-sm font-medium tabular-nums text-slate-900 outline-none transition focus:border-[#2563EB] focus:ring-2 focus:ring-[#2563EB]/15"
                  />
                </div>

                <div>
                  <label className="mb-1 block text-[11px] font-semibold text-slate-600">
                    Customer Retail (₹) <span className="text-rose-500">*</span>
                  </label>
                  <input
                    type="number"
                    min="1"
                    value={form.retailPrice}
                    onChange={(e) => handleRetailChange(e.target.value)}
                    placeholder="18990"
                    required
                    className="w-full rounded-lg border border-[#E2E8F0] bg-white px-3 py-2 text-sm font-semibold tabular-nums text-slate-900 outline-none transition focus:border-[#2563EB] focus:ring-2 focus:ring-[#2563EB]/15"
                  />
                </div>

                <div>
                  <label className="mb-1 block text-[11px] font-semibold text-slate-600">
                    Dealer Wholesale (₹)
                  </label>
                  <input
                    type="number"
                    min="0"
                    value={form.wholesalePrice}
                    onChange={(e) => {
                      setWholesaleTouched(true);
                      updateField('wholesalePrice', e.target.value);
                    }}
                    placeholder="13293"
                    className="w-full rounded-lg border border-[#E2E8F0] bg-white px-3 py-2 text-sm font-semibold tabular-nums text-emerald-700 outline-none transition focus:border-[#2563EB] focus:ring-2 focus:ring-[#2563EB]/15"
                  />
                </div>

                <div>
                  <label className="mb-1 block text-[11px] font-semibold text-slate-600">
                    Stock Qty
                  </label>
                  <input
                    type="number"
                    min="0"
                    value={form.stock}
                    onChange={(e) => updateField('stock', e.target.value)}
                    placeholder="25"
                    className="w-full rounded-lg border border-[#E2E8F0] bg-white px-3 py-2 text-sm font-medium tabular-nums text-slate-900 outline-none transition focus:border-[#2563EB] focus:ring-2 focus:ring-[#2563EB]/15"
                  />
                </div>
              </div>
            </div>

            {/* Description & Specs */}
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
              <div>
                <label className="mb-1.5 block text-xs font-semibold text-slate-700">
                  Description
                </label>
                <textarea
                  rows={4}
                  value={form.description}
                  onChange={(e) => updateField('description', e.target.value)}
                  placeholder="Describe purification stages, ideal water source, and highlights..."
                  className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm text-slate-900 outline-none transition focus:border-[#2563EB] focus:ring-2 focus:ring-[#2563EB]/15"
                />
              </div>

              <div>
                <label className="mb-1.5 block text-xs font-semibold text-slate-700">
                  Specs (one per line or comma-separated)
                </label>
                <textarea
                  rows={4}
                  value={form.specsText}
                  onChange={(e) => updateField('specsText', e.target.value)}
                  placeholder={'12L Food-Grade Tank\nUp to 2000 ppm TDS\nCopper + Alkaline Boost\n12 Months Warranty'}
                  className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm text-slate-900 outline-none transition focus:border-[#2563EB] focus:ring-2 focus:ring-[#2563EB]/15"
                />
              </div>
            </div>
          </div>

          {/* Modal Footer */}
          <div className="flex shrink-0 items-center justify-end gap-2.5 border-t border-[#E2E8F0] bg-[#F8FAFC] px-6 py-3.5">
            <button
              type="button"
              onClick={onClose}
              disabled={saving || uploading}
              className="rounded-lg border border-[#E2E8F0] bg-white px-4 py-2 text-xs font-semibold text-slate-700 transition hover:bg-slate-50 disabled:opacity-50"
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={saving || uploading}
              className="inline-flex items-center gap-1.5 rounded-lg bg-[#2563EB] px-4 py-2 text-xs font-semibold text-white shadow-sm transition hover:bg-blue-700 disabled:cursor-not-allowed disabled:opacity-60"
            >
              {saving ? (
                <>
                  <Loader2 className="h-3.5 w-3.5 animate-spin" />
                  Saving...
                </>
              ) : (
                <>
                  <Save className="h-3.5 w-3.5" />
                  {mode === 'edit' ? 'Save Changes' : 'Create Product'}
                </>
              )}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
