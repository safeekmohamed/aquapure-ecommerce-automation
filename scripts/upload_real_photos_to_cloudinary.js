#!/usr/bin/env node
/**
 * Generates studio product photos via Pollinations and uploads them directly
 * in-memory to Cloudinary (zero image files written to disk), then updates
 * mobile_app/assets/data/products.json with the returned Cloudinary secure_url values.
 *
 * Usage:
 *   node scripts/upload_real_photos_to_cloudinary.js <cloudinary_cloud_name>
 *   # or set CLOUDINARY_CLOUD_NAME=<cloudinary_cloud_name>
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
const CLOUDINARY_FOLDER = 'aquapure_products';

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

function buildPollinationsUrl(product) {
  const encodedName = encodeURIComponent(product.name);
  const seed = encodeURIComponent(product.id);
  return (
    `https://image.pollinations.ai/prompt/${encodedName}` +
    `%20commercial%20product%20photography%20isolated%20on%20pure%20white%20background%204k` +
    `?width=500&height=500&nologo=true&seed=${seed}`
  );
}

async function fetchImageBufferInMemory(url) {
  const res = await fetch(url, {
    headers: { Accept: 'image/*' },
    redirect: 'follow',
    signal: AbortSignal.timeout(45000),
  });
  if (!res.ok) {
    throw new Error(`Pollinations returned HTTP ${res.status}`);
  }
  const contentType = (res.headers.get('content-type') || 'image/jpeg').split(';')[0].trim();
  if (!contentType.startsWith('image/')) {
    throw new Error(`Unexpected content-type from Pollinations: ${contentType}`);
  }
  const arrayBuf = await res.arrayBuffer();
  if (arrayBuf.byteLength < 1024) {
    throw new Error(`Image payload too small (${arrayBuf.byteLength} bytes)`);
  }
  return { buffer: arrayBuf, contentType };
}

async function uploadToCloudinary(product, imageData, cloudName) {
  const endpoint = `https://api.cloudinary.com/v1_1/${encodeURIComponent(cloudName)}/image/upload`;
  const form = new FormData();
  const ext = imageData.contentType.includes('png') ? 'png' : 'jpg';
  const blob = new Blob([imageData.buffer], { type: imageData.contentType });

  form.append('file', blob, `${product.id}.${ext}`);
  form.append('upload_preset', UPLOAD_PRESET);
  form.append('folder', CLOUDINARY_FOLDER);
  form.append('public_id', product.id);

  const res = await fetch(endpoint, {
    method: 'POST',
    body: form,
    signal: AbortSignal.timeout(45000),
  });
  const body = await res.json().catch(() => ({}));
  if (!res.ok || !body.secure_url) {
    const errMsg = body?.error?.message || `HTTP ${res.status}`;
    throw new Error(`Cloudinary upload failed: ${errMsg}`);
  }
  return body.secure_url;
}

async function main() {
  if (!CLOUD_NAME) {
    throw new Error(
      'Missing Cloudinary cloud_name. Pass it as an argument: node scripts/upload_real_photos_to_cloudinary.js <cloud_name>',
    );
  }

  const raw = await fs.readFile(PRODUCTS_JSON_PATH, 'utf8');
  const products = JSON.parse(raw);
  if (!Array.isArray(products) || products.length === 0) {
    throw new Error(`No products found in ${PRODUCTS_JSON_PATH}`);
  }

  console.log(
    `Starting in-memory Pollinations -> Cloudinary upload for ${products.length} products (cloud: ${CLOUD_NAME}, preset: ${UPLOAD_PRESET}, folder: ${CLOUDINARY_FOLDER})...`,
  );

  const updated = [];
  for (let i = 0; i < products.length; i++) {
    const product = products[i];
    const sourceUrl = buildPollinationsUrl(product);
    console.log(`[${i + 1}/${products.length}] ${product.id} (${product.name})`);

    let secureUrl = null;
    for (let attempt = 1; attempt <= 2; attempt++) {
      try {
        const imageData = await fetchImageBufferInMemory(sourceUrl);
        secureUrl = await uploadToCloudinary(product, imageData, CLOUD_NAME);
        console.log(`  -> Uploaded: ${secureUrl}`);
        break;
      } catch (err) {
        console.warn(`  Attempt ${attempt} failed: ${err.message}`);
        if (attempt === 2) throw err;
        await sleep(1500);
      }
    }

    updated.push({
      ...product,
      imageUrl: secureUrl,
    });

    if (i < products.length - 1) {
      await sleep(1000);
    }
  }

  await fs.writeFile(
    PRODUCTS_JSON_PATH,
    `${JSON.stringify(updated, null, 2)}\n`,
    'utf8',
  );
  console.log(
    `\nSUCCESS: Updated ${updated.length} products in ${PRODUCTS_JSON_PATH} with Cloudinary secure_url links.`,
  );
}

main().catch((err) => {
  console.error('\nFAILED:', err.message);
  process.exit(1);
});
