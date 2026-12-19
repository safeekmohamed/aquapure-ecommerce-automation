#!/usr/bin/env node
/**
 * Generates 52 unique commercial Flipkart-style studio product photographs on
 * pure white backgrounds via Pollinations (in-memory only, zero files saved to
 * laptop disk) and uploads each directly to Cloudinary (`cloud_name: ehljk2aw`,
 * `upload_preset: zxx9qf1r`, `folder: aquapure_flipkart_52`), then writes all
 * 52 distinct `secure_url` links into mobile_app/assets/data/products.json.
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
const CLOUDINARY_FOLDER = 'aquapure_flipkart_52';
const CLOUDINARY_UPLOAD_URL = `https://api.cloudinary.com/v1_1/${CLOUD_NAME}/image/upload`;
const POLLINATIONS_API_KEY = (
  process.argv[2] ||
  process.env.POLLINATIONS_API_KEY ||
  ''
).trim();

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

const ANGLES = [
  'front three-quarter product angle',
  'straight-on studio hero angle',
  'slight left studio perspective',
  'clean catalog packshot angle',
];

const FINISHES_RO = [
  'sleek glossy white and royal blue wall mounted chassis with digital TDS display and glowing cyan LED strip',
  'modern pearl white cabinet with smoked sapphire water level window and chrome dispense tap',
  'premium brushed silver and midnight blue water purifier unit with LED purity indicator panel',
  'minimalist white and aqua glass-front wall mounted purifier appliance',
];

const FINISHES_COPPER = [
  'matte black and brushed pure copper alkaline water purifier with metallic copper accents and translucent tank',
  'luxury charcoal obsidian and rose-copper water purifier with visible glowing copper mineralizer core',
  'satin white and gleaming copper-gold mineral water purifier with LED ring indicator',
  'metallic dark bronze and pure copper-trimmed countertop and wall mount RO purifier',
];

function buildUniquePrompt(product, index) {
  const name = product.name || 'AquaPure Water Purifier';
  const lower = name.toLowerCase();
  const angle = ANGLES[index % ANGLES.length];

  let subject;
  if (lower.includes('under-sink') || lower.includes('under-counter')) {
    subject =
      'compact under-sink RO water purifier module with white cylindrical pressurized storage tank and brushed stainless steel gooseneck kitchen faucet';
  } else if (lower.includes('commercial') || lower.includes('50lph') || lower.includes('25lph')) {
    subject =
      'heavy duty stainless steel skid mounted commercial RO water purification plant with twin blue membrane housings and pressure gauge';
  } else if (lower.includes('tankless') || lower.includes('direct-flow')) {
    subject =
      'ultra slim modern tankless direct-flow RO water purifier appliance in matte white and silver with digital touch control panel';
  } else if (lower.includes('aquabox') || lower.includes('portable')) {
    subject =
      'compact modern countertop portable RO water purifier pitcher-station in crisp white and sky blue';
  } else if (product.category === 'Copper RO' || lower.includes('copper')) {
    const finish = FINISHES_COPPER[index % FINISHES_COPPER.length];
    subject = `${name}, ${finish}`;
  } else if (product.category === 'RO Purifiers') {
    const finish = FINISHES_RO[index % FINISHES_RO.length];
    subject = `${name}, ${finish}`;
  } else if (product.category === 'Water Dispensers') {
    if (lower.includes('usb') || lower.includes('hydropump')) {
      subject =
        'modern white and stainless steel automatic electric USB water bottle pump dispenser with gooseneck spout';
    } else if (lower.includes('deskmini') || lower.includes('table-top')) {
      subject =
        'compact white and aqua tabletop hot and cold water dispenser machine with dual push taps';
    } else if (lower.includes('ss-40') || lower.includes('industrial')) {
      subject =
        'tall brushed 304 stainless steel commercial drinking water cooler dispenser with twin chrome faucets';
    } else if (lower.includes('bottomload')) {
      subject =
        'modern sleek silver and black bottom-loading standing hot cold ambient water dispenser with three taps';
    } else {
      subject =
        'modern white and brushed steel standing hot cold water dispenser with clear 20 liter blue water bottle mounted on top';
    }
  } else if (product.category === 'Booster Pumps') {
    subject = `${name}, heavy duty black anodized metal and pure copper winding diaphragm RO booster pump with brass inlet outlet fittings and rubber mounting feet`;
  } else if (lower.includes('tds') || lower.includes('meter')) {
    subject =
      'sleek white and aqua-blue handheld digital TDS water quality tester pen with backlit LCD screen reading 042 ppm';
  } else if (lower.includes('solenoid') || lower.includes('valve')) {
    subject =
      'precision brass core 24V solenoid valve with blue electric coil and quick-connect push fittings';
  } else if (lower.includes('smps') || lower.includes('power supply')) {
    subject =
      'black waterproof sealed 24V DC SMPS power supply adapter unit with neat coiled DC cable';
  } else if (lower.includes('faucet') || lower.includes('tubing')) {
    subject =
      'chrome stainless steel gooseneck RO drinking water faucet with neat coil of white 1/4 inch RO tubing and quick-connect elbow fittings';
  } else if (lower.includes('housing') || lower.includes('bowl')) {
    subject =
      'transparent heavy duty 10 inch water pre-filter housing bowl with dark blue cap brass ports and mounting wrench';
  } else if (lower.includes('anti-scalant') || lower.includes('balls')) {
    subject =
      'clear sealed jar of translucent white siliphos anti-scalant mineral dosing spheres for RO water filters';
  } else {
    subject = `${name}, crisp new multi-stage white blue and green cylindrical RO sediment carbon membrane and mineral water filter cartridge kit`;
  }

  return `${subject}, ${angle}, commercial Flipkart e-commerce studio product photography isolated on pure white background, crisp studio lighting, sharp focus, no text, no watermark`;
}

function buildPollinationsUrl(prompt, index) {
  const base = POLLINATIONS_API_KEY
    ? 'https://gen.pollinations.ai/image'
    : 'https://image.pollinations.ai/prompt';
  return (
    `${base}/${encodeURIComponent(prompt)}` +
    `?width=600&height=600&nologo=true&seed=${1000 + index}`
  );
}

async function fetchImageBufferInMemory(url) {
  const headers = { Accept: 'image/*' };
  if (POLLINATIONS_API_KEY) {
    headers.Authorization = `Bearer ${POLLINATIONS_API_KEY}`;
  }
  const res = await fetch(url, {
    method: 'GET',
    headers,
    redirect: 'follow',
    signal: AbortSignal.timeout(35000),
  });
  if (!res.ok) {
    const errCt = (res.headers.get('content-type') || '').toLowerCase();
    const isText = errCt.includes('json') || errCt.startsWith('text/');
    const bodyText = isText ? (await res.text().catch(() => '')).slice(0, 300) : '';
    const err = new Error(`Pollinations HTTP ${res.status} ${bodyText}`.trim());
    err.status = res.status;
    const retryMatch = bodyText.match(/Retry after (\d+)s/i);
    if (retryMatch) {
      err.retryAfterMs = (Number(retryMatch[1]) + 2) * 1000;
    }
    throw err;
  }
  const contentType = (res.headers.get('content-type') || 'image/jpeg')
    .split(';')[0]
    .trim()
    .toLowerCase();
  if (!contentType.startsWith('image/') || contentType.includes('svg')) {
    throw new Error(`Invalid image MIME type: ${contentType}`);
  }
  const buffer = await res.arrayBuffer();
  if (buffer.byteLength < 2048) {
    throw new Error(`Image payload too small (${buffer.byteLength} bytes)`);
  }
  return { buffer, contentType };
}

async function uploadToCloudinary(product, imageData) {
  const form = new FormData();
  const ext = imageData.contentType.includes('png') ? 'png' : 'jpg';
  const blob = new Blob([imageData.buffer], { type: imageData.contentType });

  form.append('file', blob, `${product.id}.${ext}`);
  form.append('upload_preset', UPLOAD_PRESET);
  form.append('folder', CLOUDINARY_FOLDER);
  form.append('public_id', product.id);

  const res = await fetch(CLOUDINARY_UPLOAD_URL, {
    method: 'POST',
    body: form,
    signal: AbortSignal.timeout(35000),
  });
  const body = await res.json().catch(() => ({}));
  if (!res.ok || !body.secure_url) {
    throw new Error(body?.error?.message || `Cloudinary HTTP ${res.status}`);
  }
  return body.secure_url;
}

async function main() {
  const raw = await fs.readFile(PRODUCTS_JSON_PATH, 'utf8');
  const products = JSON.parse(raw);
  if (!Array.isArray(products) || products.length !== 52) {
    throw new Error(
      `Expected 52 products in ${PRODUCTS_JSON_PATH}, got ${Array.isArray(products) ? products.length : 0}`,
    );
  }

  console.log(
    `Generating & uploading 52 unique Flipkart-style product photos to Cloudinary (cloud: ${CLOUD_NAME}, folder: ${CLOUDINARY_FOLDER})...\n`,
  );

  const updated = [...products];
  const baseDelayMs = POLLINATIONS_API_KEY ? 1200 : 46000;

  for (let i = 0; i < updated.length; i++) {
    const product = updated[i];
    if (
      typeof product.imageUrl === 'string' &&
      product.imageUrl.includes(`/${CLOUDINARY_FOLDER}/${product.id}`)
    ) {
      console.log(`[${i + 1}/52] ${product.id} already uploaded -> ${product.imageUrl}`);
      continue;
    }

    const prompt = buildUniquePrompt(product, i);
    const sourceUrl = buildPollinationsUrl(prompt, i);
    let secureUrl = null;

    for (let attempt = 1; attempt <= 4; attempt++) {
      try {
        const imageData = await fetchImageBufferInMemory(sourceUrl);
        secureUrl = await uploadToCloudinary(product, imageData);
        console.log(`[${i + 1}/52] ${product.id} -> ${secureUrl}`);
        break;
      } catch (err) {
        console.warn(
          `[${i + 1}/52] ${product.id} attempt ${attempt}/4 failed: ${err.message}`,
        );
        if (attempt === 4) {
          throw new Error(
            `Failed after 4 attempts on ${product.id}: ${err.message}`,
          );
        }
        const waitMs = err.retryAfterMs || (err.status === 402 ? 46000 : 3000 * attempt);
        await sleep(waitMs);
      }
    }

    updated[i] = {
      ...product,
      imageUrl: secureUrl,
    };

    // Persist checkpoint after each upload so progress is never lost
    await fs.writeFile(
      PRODUCTS_JSON_PATH,
      `${JSON.stringify(updated, null, 2)}\n`,
      'utf8',
    );

    if (i < updated.length - 1) {
      await sleep(baseDelayMs);
    }
  }

  const urlSet = new Set(updated.map((p) => p.imageUrl));
  if (urlSet.size !== 52) {
    throw new Error(`Expected 52 unique Cloudinary URLs, got ${urlSet.size}`);
  }

  console.log(
    `\nSUCCESS: Saved 52/52 UNIQUE Cloudinary URLs (UNIQUE_URLS: ${urlSet.size}) into ${PRODUCTS_JSON_PATH}`,
  );
}

main().catch((err) => {
  console.error('\nFAILED:', err.message);
  process.exit(1);
});
