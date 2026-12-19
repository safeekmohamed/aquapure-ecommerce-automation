#!/usr/bin/env node
/**
 * Generates 5 master white-background studio product photos via Pollinations,
 * uploads each directly in-memory to Cloudinary (0 image files written to disk),
 * prints all 5 secure_url values, and maps all 52 items in
 * mobile_app/assets/data/products.json to their matching category Cloudinary URL.
 *
 * Usage:
 *   node scripts/upload_5_master_cloudinary.js <cloudinary_cloud_name>
 *   # or CLOUDINARY_CLOUD_NAME=<cloud_name> node scripts/upload_5_master_cloudinary.js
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

const CLOUD_NAME = (process.argv[2] || process.env.CLOUDINARY_CLOUD_NAME || '').trim();
const UPLOAD_PRESET = 'zxx9qf1r';
const CLOUDINARY_FOLDER = 'aquapure_catalog';

const MASTER_PROMPTS = {
  purifier:
    'modern white and blue wall mounted RO water purifier appliance studio product photo on pure white background',
  copper:
    'matte black and copper alkaline RO water purifier studio product photo on pure white background',
  dispenser:
    'standing hot and cold water dispenser with 20 liter water bottle on top studio photo on pure white background',
  pump:
    '100 gpd black and copper diaphragm RO booster pump studio product photo on pure white background',
  filter:
    '5 stage RO water purifier sediment carbon membrane filter cartridge kit studio photo on pure white background',
};

const CATEGORY_TO_MASTER_KEY = {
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

function buildPollinationsUrl(prompt) {
  return (
    `https://image.pollinations.ai/prompt/${encodeURIComponent(prompt)}` +
    '?width=500&height=500&nologo=true&seed=101'
  );
}

async function fetchImageInMemory(url) {
  const res = await fetch(url, {
    headers: { Accept: 'image/*' },
    redirect: 'follow',
    signal: AbortSignal.timeout(25000),
  });
  if (!res.ok) {
    throw new Error(`Pollinations HTTP ${res.status}`);
  }
  const contentType = (res.headers.get('content-type') || 'image/jpeg')
    .split(';')[0]
    .trim();
  if (!contentType.startsWith('image/')) {
    throw new Error(`Unexpected MIME type: ${contentType}`);
  }
  const buffer = await res.arrayBuffer();
  if (buffer.byteLength < 1024) {
    throw new Error(`Payload too small (${buffer.byteLength} bytes)`);
  }
  return { buffer, contentType };
}

async function uploadToCloudinary(masterKey, imageData, cloudName) {
  const endpoint = `https://api.cloudinary.com/v1_1/${encodeURIComponent(cloudName)}/image/upload`;
  const form = new FormData();
  const ext = imageData.contentType.includes('png') ? 'png' : 'jpg';
  const blob = new Blob([imageData.buffer], { type: imageData.contentType });

  form.append('file', blob, `aquapure_${masterKey}.${ext}`);
  form.append('upload_preset', UPLOAD_PRESET);
  form.append('folder', CLOUDINARY_FOLDER);
  form.append('public_id', `master_${masterKey}`);

  const res = await fetch(endpoint, {
    method: 'POST',
    body: form,
    signal: AbortSignal.timeout(25000),
  });
  const body = await res.json().catch(() => ({}));
  if (!res.ok || !body.secure_url) {
    const errMsg = body?.error?.message || `HTTP ${res.status}`;
    throw new Error(`Cloudinary error: ${errMsg}`);
  }
  return body.secure_url;
}

async function main() {
  if (!CLOUD_NAME) {
    throw new Error(
      'Missing Cloudinary cloud_name. Run: node scripts/upload_5_master_cloudinary.js <cloud_name>',
    );
  }

  const masterUrls = {};
  const entries = Object.entries(MASTER_PROMPTS);
  for (let i = 0; i < entries.length; i++) {
    const [key, prompt] = entries[i];
    const sourceUrl = buildPollinationsUrl(prompt);
    for (let attempt = 1; attempt <= 3; attempt++) {
      try {
        const img = await fetchImageInMemory(sourceUrl);
        const secureUrl = await uploadToCloudinary(key, img, CLOUD_NAME);
        masterUrls[key] = secureUrl;
        console.log(`[${i + 1}/${entries.length}] ${key}: ${secureUrl}`);
        break;
      } catch (err) {
        console.warn(
          `[${i + 1}/${entries.length}] ${key} attempt ${attempt}/3 failed: ${err.message}`,
        );
        if (attempt === 3) throw err;
        await sleep(1500 * attempt);
      }
    }
  }

  const raw = await fs.readFile(PRODUCTS_JSON_PATH, 'utf8');
  const products = JSON.parse(raw);
  if (!Array.isArray(products) || products.length === 0) {
    throw new Error(`No products found in ${PRODUCTS_JSON_PATH}`);
  }

  const updated = products.map((product) => {
    const isCopperName = (product.name || '').toLowerCase().includes('copper');
    const masterKey =
      CATEGORY_TO_MASTER_KEY[product.category] ||
      (isCopperName ? 'copper' : 'purifier');
    return {
      ...product,
      imageUrl: masterUrls[masterKey],
    };
  });

  await fs.writeFile(
    PRODUCTS_JSON_PATH,
    `${JSON.stringify(updated, null, 2)}\n`,
    'utf8',
  );
  console.log(
    `\nSUCCESS: Mapped ${updated.length} products in ${PRODUCTS_JSON_PATH} to 5 Cloudinary master URLs.`,
  );
}

main().catch((err) => {
  console.error('\nFAILED:', err.message);
  process.exit(1);
});
