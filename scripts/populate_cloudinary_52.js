#!/usr/bin/env node
/**
 * Generates studio white-background product photos via Pollinations and uploads
 * them directly in-memory to Cloudinary (0 image files written to disk), printing
 * 1/52 .. 52/52 progress and saving all 52 secure_url links into
 * mobile_app/assets/data/products.json.
 *
 * Usage:
 *   node scripts/populate_cloudinary_52.js <cloudinary_cloud_name>
 *   # or CLOUDINARY_CLOUD_NAME=<cloud_name> node scripts/populate_cloudinary_52.js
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
const CLOUDINARY_FOLDER = 'aquapure_52';

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

function buildPollinationsUrl(product) {
  return (
    `https://image.pollinations.ai/prompt/${encodeURIComponent(product.name)}` +
    `%20isolated%20on%20pure%20white%20background%208k` +
    `?width=500&height=500&nologo=true&seed=${encodeURIComponent(product.id)}`
  );
}

async function fetchImageInMemory(url) {
  const res = await fetch(url, {
    headers: { Accept: 'image/*' },
    redirect: 'follow',
    signal: AbortSignal.timeout(45000),
  });
  if (!res.ok) {
    throw new Error(`Image source HTTP ${res.status}`);
  }
  const contentType = (res.headers.get('content-type') || 'image/jpeg')
    .split(';')[0]
    .trim();
  if (!contentType.startsWith('image/')) {
    throw new Error(`Invalid image MIME type: ${contentType}`);
  }
  const buffer = await res.arrayBuffer();
  if (buffer.byteLength < 1024) {
    throw new Error(`Image payload too small (${buffer.byteLength} bytes)`);
  }
  return { buffer, contentType };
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
    throw new Error(`Cloudinary upload error: ${errMsg}`);
  }
  return body.secure_url;
}

async function main() {
  if (!CLOUD_NAME) {
    throw new Error(
      'Missing Cloudinary cloud_name. Pass it as CLI arg: node scripts/populate_cloudinary_52.js <cloud_name>',
    );
  }

  const raw = await fs.readFile(PRODUCTS_JSON_PATH, 'utf8');
  const products = JSON.parse(raw);
  if (!Array.isArray(products) || products.length !== 52) {
    throw new Error(
      `Expected 52 products in ${PRODUCTS_JSON_PATH}, found ${Array.isArray(products) ? products.length : 0}`,
    );
  }

  const updated = [];
  for (let i = 0; i < products.length; i++) {
    const product = products[i];
    const sourceUrl = buildPollinationsUrl(product);
    let secureUrl = null;

    for (let attempt = 1; attempt <= 3; attempt++) {
      try {
        const imageData = await fetchImageInMemory(sourceUrl);
        secureUrl = await uploadToCloudinary(product, imageData, CLOUD_NAME);
        console.log(`${i + 1}/${products.length} ${product.id} -> ${secureUrl}`);
        break;
      } catch (err) {
        console.warn(
          `${i + 1}/${products.length} ${product.id} attempt ${attempt}/3 failed: ${err.message}`,
        );
        if (attempt === 3) throw err;
        await sleep(2000 * attempt);
      }
    }

    updated.push({
      ...product,
      imageUrl: secureUrl,
    });

    if (i < products.length - 1) {
      await sleep(1500);
    }
  }

  await fs.writeFile(
    PRODUCTS_JSON_PATH,
    `${JSON.stringify(updated, null, 2)}\n`,
    'utf8',
  );
  console.log(`SUCCESS: Saved 52/52 Cloudinary URLs into ${PRODUCTS_JSON_PATH}`);
}

main().catch((err) => {
  console.error('FAILED:', err.message);
  process.exit(1);
});
