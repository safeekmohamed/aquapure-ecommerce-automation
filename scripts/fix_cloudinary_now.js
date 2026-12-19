#!/usr/bin/env node
/**
 * Fetches 5 real product photographs (Purifiers, Copper RO, Dispensers, Pumps,
 * Filters & Spares) with `User-Agent: Mozilla/5.0` and HTTP 200 verification,
 * uploads each directly to Cloudinary (`cloud_name: ehljk2aw`,
 * `upload_preset: zxx9qf1r`, zero disk writes), prints the 5 Cloudinary
 * secure_url values, and updates all 52 products in
 * mobile_app/assets/data/products.json.
 */

import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const ROOT_DIR = path.resolve(__dirname, '..');
const PRODUCTS_JSON_PATH = path.join(
  ROOT_DIR,
  'mobile_app',
  'assets',
  'data',
  'products.json',
);

const CLOUD_NAME = 'ehljk2aw';
const UPLOAD_PRESET = 'zxx9qf1r';
const CLOUDINARY_FOLDER = 'aquapure_catalog';
const CLOUDINARY_UPLOAD_URL = `https://api.cloudinary.com/v1_1/${CLOUD_NAME}/image/upload`;
const BROWSER_UA =
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

const SLOTS = [
  {
    key: 'purifier',
    label: 'Purifiers',
    queries: [
      'water purifier filter kitchen appliance',
      'drinking water filter tap kitchen',
    ],
    wikimediaFallback:
      'https://upload.wikimedia.org/wikipedia/commons/0/02/Eureka_Forbes_RO_water_purifier.jpg',
  },
  {
    key: 'copper',
    label: 'Copper RO',
    queries: [
      'copper water bottle',
      'copper water pot',
    ],
    wikimediaFallback:
      'https://thumb.wikimedia.org/wikipedia/commons/thumb/1/13/Copper_water_bottle.jpg/960px-Copper_water_bottle.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=thumbnail',
  },
  {
    key: 'dispenser',
    label: 'Dispensers',
    queries: [
      'water dispenser',
      'water cooler',
    ],
    wikimediaFallback:
      'https://thumb.wikimedia.org/wikipedia/commons/thumb/d/d6/Water-dispenser-aqua-clara.jpg/960px-Water-dispenser-aqua-clara.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=thumbnail',
  },
  {
    key: 'pump',
    label: 'Pumps',
    queries: [
      'diaphragm pump',
      'centrifugal pump',
    ],
    wikimediaFallback:
      'https://thumb.wikimedia.org/wikipedia/commons/thumb/9/9e/Diaphragm_pump.JPG/960px-Diaphragm_pump.JPG?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=thumbnail',
  },
  {
    key: 'filter',
    label: 'Filters & Spares',
    queries: [
      'carbon water filter',
      'brass ball valve',
    ],
    wikimediaFallback:
      'https://thumb.wikimedia.org/wikipedia/commons/thumb/2/29/Carbon_water_filter.jpg/960px-Carbon_water_filter.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=thumbnail',
  },
];

const CATEGORY_TO_SLOT = {
  'RO Purifiers': 'purifier',
  'RO+UV Systems': 'purifier',
  'Water Purifiers': 'purifier',
  'Copper RO': 'copper',
  'Water Dispensers': 'dispenser',
  Dispensers: 'dispenser',
  'Booster Pumps': 'pump',
  'Filters & Spares': 'filter',
  Filters: 'filter',
  Spares: 'filter',
};

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

async function searchWikimediaUrls(query) {
  const params = new URLSearchParams({
    action: 'query',
    generator: 'search',
    gsrnamespace: '6',
    gsrsearch: query,
    gsrlimit: '8',
    prop: 'imageinfo',
    iiprop: 'url|mime|size',
    iiurlwidth: '800',
    format: 'json',
    origin: '*',
  });
  const url = `https://commons.wikimedia.org/w/api.php?${params.toString()}`;
  try {
    const res = await fetch(url, {
      headers: {
        'User-Agent': 'AquaPureCatalogBot/1.0 (https://aquapure-16fa3.firebaseapp.com)',
        Accept: 'application/json',
      },
      signal: AbortSignal.timeout(10000),
    });
    if (!res.ok) return [];
    const data = await res.json();
    const pages = Object.values(data?.query?.pages || {});
    return pages
      .map((p) => {
        const info = p?.imageinfo?.[0];
        if (!info) return null;
        const mime = (info.mime || '').toLowerCase();
        if (!mime.startsWith('image/') || mime.includes('svg') || mime.includes('tiff')) {
          return null;
        }
        return info.thumburl || info.url;
      })
      .filter((u) => typeof u === 'string' && u.startsWith('https://'));
  } catch {
    return [];
  }
}

async function searchUnsplashUrls(query) {
  const url = `https://unsplash.com/napi/search/photos?query=${encodeURIComponent(query)}&per_page=8`;
  try {
    const res = await fetch(url, {
      headers: {
        'User-Agent': BROWSER_UA,
        Accept: 'application/json',
      },
      signal: AbortSignal.timeout(10000),
    });
    if (!res.ok) return [];
    const data = await res.json();
    return (data?.results || [])
      .map((item) => item?.urls?.regular || item?.urls?.small)
      .filter((u) => typeof u === 'string' && u.startsWith('https://'));
  } catch {
    return [];
  }
}

async function searchPexelsUrls(query) {
  const url = `https://www.pexels.com/search/${encodeURIComponent(query)}/`;
  try {
    const res = await fetch(url, {
      headers: {
        'User-Agent': BROWSER_UA,
        Accept: 'text/html',
      },
      signal: AbortSignal.timeout(10000),
    });
    if (!res.ok) return [];
    const html = await res.text();
    const matches = html.match(
      /https:\/\/images\.pexels\.com\/photos\/\d+\/pexels-photo-\d+\.jpeg[^"'\s<]*/g,
    );
    return [...new Set(matches || [])]
      .slice(0, 8)
      .map((u) => `${u.split('?')[0]}?auto=compress&cs=tinysrgb&w=600`);
  } catch {
    return [];
  }
}

async function verifyAndDownloadInMemory(imageUrl) {
  const isWiki = imageUrl.includes('wikimedia.org');
  const res = await fetch(imageUrl, {
    method: 'GET',
    headers: {
      'User-Agent': isWiki
        ? 'AquaPureCatalogBot/1.0 (https://aquapure-16fa3.firebaseapp.com)'
        : BROWSER_UA,
      Accept: 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
    },
    redirect: 'follow',
    signal: AbortSignal.timeout(15000),
  });
  if (res.status !== 200) {
    throw new Error(`HTTP ${res.status} for ${imageUrl}`);
  }
  const ct = (res.headers.get('content-type') || '').toLowerCase();
  if (!ct.startsWith('image/') || ct.includes('svg')) {
    throw new Error(`Non-image content-type (${ct}) for ${imageUrl}`);
  }
  const buffer = await res.arrayBuffer();
  if (buffer.byteLength < 2048) {
    throw new Error(`Tiny payload (${buffer.byteLength} bytes)`);
  }
  return {
    verifiedUrl: res.url || imageUrl,
    contentType: ct.split(';')[0].trim(),
    buffer,
  };
}

async function uploadToCloudinary(slotKey, imageData) {
  const form = new FormData();
  const ext = imageData.contentType.includes('png') ? 'png' : 'jpg';
  const blob = new Blob([imageData.buffer], { type: imageData.contentType });

  form.append('file', blob, `aquapure_${slotKey}.${ext}`);
  form.append('upload_preset', UPLOAD_PRESET);
  form.append('folder', CLOUDINARY_FOLDER);
  form.append('public_id', `cat_${slotKey}`);

  const res = await fetch(CLOUDINARY_UPLOAD_URL, {
    method: 'POST',
    body: form,
    signal: AbortSignal.timeout(30000),
  });
  const body = await res.json().catch(() => ({}));
  if (!res.ok || !body.secure_url) {
    throw new Error(body?.error?.message || `Cloudinary HTTP ${res.status}`);
  }
  return body.secure_url;
}

async function resolveSlotImage(slot) {
  const candidates = [];
  const wikiFallbackPool = [];
  for (const q of slot.queries) {
    const [pexelsHits, unsplashHits, wikiHits] = await Promise.all([
      searchPexelsUrls(q),
      searchUnsplashUrls(q),
      searchWikimediaUrls(q),
    ]);
    candidates.push(...pexelsHits, ...unsplashHits);
    wikiFallbackPool.push(...wikiHits);
  }
  candidates.push(slot.wikimediaFallback, ...wikiFallbackPool);

  for (const candidateUrl of [...new Set(candidates)]) {
    try {
      const downloaded = await verifyAndDownloadInMemory(candidateUrl);
      console.log(
        `  [${slot.label}] 200 OK (${downloaded.contentType}) <- ${downloaded.verifiedUrl}`,
      );
      return downloaded;
    } catch {
      // Try next candidate
    }
    await sleep(150);
  }
  throw new Error(`All image candidates failed for ${slot.label}`);
}

async function main() {
  console.log(
    `Resolving & uploading 5 real product photos to Cloudinary (cloud: ${CLOUD_NAME}, preset: ${UPLOAD_PRESET})...\n`,
  );

  const cloudinaryUrls = {};
  for (const slot of SLOTS) {
    const imageData = await resolveSlotImage(slot);
    const secureUrl = await uploadToCloudinary(slot.key, imageData);
    cloudinaryUrls[slot.key] = secureUrl;
    console.log(`  => Cloudinary [${slot.label}]: ${secureUrl}\n`);
    await sleep(300);
  }

  console.log('=== 5 VERIFIED CLOUDINARY URLS ===');
  for (const slot of SLOTS) {
    console.log(`${slot.label}: ${cloudinaryUrls[slot.key]}`);
  }

  const raw = await fs.readFile(PRODUCTS_JSON_PATH, 'utf8');
  const products = JSON.parse(raw);
  if (!Array.isArray(products) || products.length !== 52) {
    throw new Error(
      `Expected 52 products in ${PRODUCTS_JSON_PATH}, got ${Array.isArray(products) ? products.length : 0}`,
    );
  }

  const updated = products.map((product) => {
    const isCopperName = (product.name || '').toLowerCase().includes('copper');
    const slotKey =
      CATEGORY_TO_SLOT[product.category] ||
      (isCopperName ? 'copper' : 'purifier');
    return {
      ...product,
      imageUrl: cloudinaryUrls[slotKey],
    };
  });

  await fs.writeFile(
    PRODUCTS_JSON_PATH,
    `${JSON.stringify(updated, null, 2)}\n`,
    'utf8',
  );
  console.log(
    `\nSUCCESS: Overwrote all ${updated.length} items in ${PRODUCTS_JSON_PATH} with Cloudinary URLs.`,
  );
}

main().catch((err) => {
  console.error('\nFAILED:', err.message);
  process.exit(1);
});
