#!/usr/bin/env node
/**
 * Fetches and HTTP-verifies real product photographs from Wikimedia Commons
 * and Openverse public APIs, then populates mobile_app/assets/data/products.json
 * with 52 AquaPure products across 5 exact categories:
 *   - 14 RO Purifiers
 *   - 10 Copper RO
 *   -  8 Water Dispensers
 *   -  8 Booster Pumps
 *   - 12 Filters & Spares
 */

import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const ROOT_DIR = path.resolve(__dirname, '..');
const OUTPUT_PATH = path.join(
  ROOT_DIR,
  'mobile_app',
  'assets',
  'data',
  'products.json',
);

const USER_AGENT =
  'AquaPureCatalogBot/1.0 (https://aquapure-16fa3.firebaseapp.com; contact@aquapure.local)';

const CATEGORY_TARGETS = {
  'RO Purifiers': 14,
  'Copper RO': 10,
  'Water Dispensers': 8,
  'Booster Pumps': 8,
  'Filters & Spares': 12,
};

const CATEGORY_QUERIES = {
  'RO Purifiers': [
    'Eureka Forbes water purifier',
    'water purifier India',
    'reverse osmosis system',
    'under sink water filter',
    'kitchen water filter faucet',
    'drinking water filtration',
  ],
  'Copper RO': [
    'copper water bottle',
    'copper water pot',
    'water filter pitcher',
    'stainless steel water filter',
    'kitchen tap water filter',
  ],
  'Water Dispensers': [
    'water dispenser',
    'water cooler',
    'bottom load water dispenser',
    'drinking water cooler',
  ],
  'Booster Pumps': [
    'diaphragm pump',
    'electric water pump',
    'submersible water pump',
    'centrifugal pump',
    'booster pump',
  ],
  'Filters & Spares': [
    'carbon water filter',
    'water filter cartridge',
    'brass ball valve',
    'solenoid valve',
    'kitchen faucet',
    'pressure gauge valve',
    'water meter pipe',
  ],
};

const PRODUCTS = [
  // ======================== RO PURIFIERS (14) ========================
  {
    id: 'aqua-ro-01',
    name: 'AquaPure Grand+ RO+UV+UF+TDS',
    category: 'RO Purifiers',
    retailPrice: 18990.0,
    wholesalePrice: 13293.0,
    minTds: 200,
    maxTds: 2000,
    stages: '8-Stage RO+UV+UF+Mineral',
    capacityLiters: 12.0,
    warrantyMonths: 12,
    rating: 4.8,
    stock: 45,
    description:
      'Flagship smart wall-mounted RO+UV+UF purifier with active alkaline mineralizer and digital TDS display.',
    specs: [
      '12L Detachable Tank',
      'Up to 2000 ppm TDS',
      'Zinc + Mineral Boost',
      'Smart Filter Alert',
    ],
  },
  {
    id: 'aqua-ro-02',
    name: 'AquaPure Crystal Pro RO+UV+UF',
    category: 'RO Purifiers',
    retailPrice: 16490.0,
    wholesalePrice: 11543.0,
    minTds: 250,
    maxTds: 1800,
    stages: '7-Stage RO+UV+UF',
    capacityLiters: 10.0,
    warrantyMonths: 12,
    rating: 4.7,
    stock: 60,
    description:
      'Dual RO+UV purification with mineralizer cartridge and zero-wastage recovery mode.',
    specs: [
      '10L Food-Grade Tank',
      'UV-C LED Sterilizer',
      'Mineral Balance',
      'Zero Water Wastage Mode',
    ],
  },
  {
    id: 'aqua-ro-03',
    name: 'AquaPure Glacier Alkaline RO+UV',
    category: 'RO Purifiers',
    retailPrice: 21500.0,
    wholesalePrice: 15050.0,
    minTds: 300,
    maxTds: 2200,
    stages: '9-Stage Alkaline RO+UV',
    capacityLiters: 15.0,
    warrantyMonths: 24,
    rating: 4.9,
    stock: 30,
    description:
      'High-recovery alkaline RO system maintaining pH 8.0-8.5, built for hard borewell water up to 2200 ppm.',
    specs: [
      '15L Mega Tank',
      'pH 8.5 Alkaline Cartridge',
      'High-Recovery Membrane',
      '24-Month Warranty',
    ],
  },
  {
    id: 'aqua-ro-04',
    name: 'AquaPure SlimFit Under-Sink RO+UV',
    category: 'RO Purifiers',
    retailPrice: 22990.0,
    wholesalePrice: 16093.0,
    minTds: 200,
    maxTds: 2000,
    stages: '7-Stage Under-Counter RO+UV',
    capacityLiters: 8.0,
    warrantyMonths: 24,
    rating: 4.8,
    stock: 25,
    description:
      'Space-saving under-the-counter RO+UV purifier with brushed stainless steel pressure faucet and 8L hydro-pneumatic tank.',
    specs: [
      'Under-Sink Design',
      'SS 304 Faucet Included',
      '8L Pressurized Tank',
      '60% Water Recovery',
    ],
  },
  {
    id: 'aqua-ro-05',
    name: 'AquaPure EcoSmart RO+UV',
    category: 'RO Purifiers',
    retailPrice: 12990.0,
    wholesalePrice: 9093.0,
    minTds: 200,
    maxTds: 1500,
    stages: '6-Stage RO+UV',
    capacityLiters: 9.0,
    warrantyMonths: 12,
    rating: 4.5,
    stock: 80,
    description:
      'Compact budget-friendly RO+UV system tailored for urban apartments with mixed municipal and tanker water.',
    specs: [
      '9L Storage Tank',
      '15L/hr Purification',
      'Auto Shut-Off',
      'Wall/Countertop Mount',
    ],
  },
  {
    id: 'aqua-ro-06',
    name: 'AquaPure Titanium 50LPH Commercial RO+UV',
    category: 'RO Purifiers',
    retailPrice: 34500.0,
    wholesalePrice: 24150.0,
    minTds: 300,
    maxTds: 2500,
    stages: '6-Stage Commercial RO+UV',
    capacityLiters: 50.0,
    warrantyMonths: 12,
    rating: 4.9,
    stock: 18,
    description:
      'Heavy-duty 50 LPH commercial RO+UV skid engineered for offices, clinics, cafes, and schools.',
    specs: [
      '50 Liters/Hour Flow',
      'Dual 300 GPD Pumps',
      'SS Skid Frame',
      'Industrial UV Chamber',
    ],
  },
  {
    id: 'aqua-ro-07',
    name: 'AquaPure Prime Hot & Ambient RO+UV',
    category: 'RO Purifiers',
    retailPrice: 26900.0,
    wholesalePrice: 18830.0,
    minTds: 200,
    maxTds: 1800,
    stages: '8-Stage RO+UV+Hot',
    capacityLiters: 10.0,
    warrantyMonths: 12,
    rating: 4.7,
    stock: 22,
    description:
      'Instant hot (85°C), warm (45°C), and ambient purified water with child-safety lock.',
    specs: [
      'Instant 85°C Hot Water',
      'Baby Formula 45°C Preset',
      'Child Lock Tap',
      '10L Tank',
    ],
  },
  {
    id: 'aqua-ro-08',
    name: 'AquaPure MaxFlow 25LPH Semi-Commercial RO',
    category: 'RO Purifiers',
    retailPrice: 24990.0,
    wholesalePrice: 17493.0,
    minTds: 300,
    maxTds: 2200,
    stages: '5-Stage Heavy RO+UV',
    capacityLiters: 25.0,
    warrantyMonths: 12,
    rating: 4.8,
    stock: 30,
    description:
      'Compact 25 LPH wall/floor RO unit suitable for small restaurants, hostels, and gyms.',
    specs: [
      '25L/hr Purification',
      'Twin 100 GPD Membranes',
      'Flush Auto Valve',
      'Powder-Coated Frame',
    ],
  },
  {
    id: 'aqua-ro-09',
    name: 'AquaPure Zen IoT Smart RO+UV',
    category: 'RO Purifiers',
    retailPrice: 24490.0,
    wholesalePrice: 17143.0,
    minTds: 200,
    maxTds: 2000,
    stages: '8-Stage Wi-Fi RO+UV+MTDS',
    capacityLiters: 11.0,
    warrantyMonths: 24,
    rating: 4.9,
    stock: 27,
    description:
      'Wi-Fi connected purifier tracking daily water consumption, input/output TDS, and filter life in real time.',
    specs: [
      'Live TDS Telemetry',
      '11L Steel Tank',
      'UV-LED in Tank',
      '24-Month Warranty',
    ],
  },
  {
    id: 'aqua-ro-10',
    name: 'AquaPure Pearl Mineral RO+UF',
    category: 'RO Purifiers',
    retailPrice: 14490.0,
    wholesalePrice: 10143.0,
    minTds: 250,
    maxTds: 1600,
    stages: '6-Stage RO+UF+TDS',
    capacityLiters: 10.0,
    warrantyMonths: 12,
    rating: 4.6,
    stock: 52,
    description:
      'Clean minimalist kitchen purifier featuring food-grade ABS body and TDS modulator valve.',
    specs: [
      '10L Tank Capacity',
      'TDS Controller Valve',
      'Auto Flush Cycle',
      '12L/hr Output',
    ],
  },
  {
    id: 'aqua-ro-11',
    name: 'AquaPure SteelGuard SS-Tank RO+UV',
    category: 'RO Purifiers',
    retailPrice: 23500.0,
    wholesalePrice: 16450.0,
    minTds: 250,
    maxTds: 2000,
    stages: '7-Stage RO+UV+SS304',
    capacityLiters: 10.0,
    warrantyMonths: 24,
    rating: 4.8,
    stock: 35,
    description:
      'Equipped with a surgical-grade SS 304 stainless steel storage tank for zero plastic contact.',
    specs: [
      '10L SS 304 Steel Tank',
      'Surgical Hygiene',
      'In-Tank UV LED',
      'High-Flow RO Membrane',
    ],
  },
  {
    id: 'aqua-ro-12',
    name: 'AquaPure Borewell Beast High-TDS RO',
    category: 'RO Purifiers',
    retailPrice: 17990.0,
    wholesalePrice: 12593.0,
    minTds: 500,
    maxTds: 2500,
    stages: '7-Stage High-TDS RO+UF',
    capacityLiters: 12.0,
    warrantyMonths: 12,
    rating: 4.7,
    stock: 44,
    description:
      'Engineered specifically for high-salinity borewell water up to 2500 ppm TDS with anti-scalant pre-filter.',
    specs: [
      'Up to 2500 ppm TDS',
      'Anti-Scalant Cartridge',
      '100 GPD Booster Pump',
      '12L Tank',
    ],
  },
  {
    id: 'aqua-ro-13',
    name: 'AquaPure Tankless Direct-Flow 600 GPD RO',
    category: 'RO Purifiers',
    retailPrice: 28900.0,
    wholesalePrice: 20230.0,
    minTds: 200,
    maxTds: 1800,
    stages: '5-Stage Tankless 600 GPD RO',
    capacityLiters: 0.0,
    warrantyMonths: 24,
    rating: 4.9,
    stock: 16,
    description:
      'Zero-tank instant-flow 1.6 L/min purifier eliminating stagnant stored water forever.',
    specs: [
      '1.6L/min Instant Flow',
      '2:1 Pure-to-Drain Ratio',
      'Compact Slim Profile',
      'Filter Reset LED',
    ],
  },
  {
    id: 'aqua-ro-14',
    name: 'AquaPure AquaBox Compact Countertop RO',
    category: 'RO Purifiers',
    retailPrice: 11990.0,
    wholesalePrice: 8393.0,
    minTds: 200,
    maxTds: 1400,
    stages: '5-Stage Portable Countertop RO',
    capacityLiters: 6.0,
    warrantyMonths: 12,
    rating: 4.5,
    stock: 50,
    description:
      'Plug-and-play countertop RO requiring zero plumbing modifications—ideal for rented homes.',
    specs: [
      'Zero Plumbing Needed',
      '6L Removable Pitcher',
      'Compact Footprint',
      'One-Touch Dispense',
    ],
  },

  // ======================== COPPER RO (10) ========================
  {
    id: 'aqua-cr-01',
    name: 'AquaPure Copper Shield RO+UV+MTDS',
    category: 'Copper RO',
    retailPrice: 19490.0,
    wholesalePrice: 13643.0,
    minTds: 200,
    maxTds: 2000,
    stages: '8-Stage Copper RO+UV+UF',
    capacityLiters: 12.0,
    warrantyMonths: 24,
    rating: 4.9,
    stock: 42,
    description:
      '99.9% pure active copper-infused RO+UV purifier balancing essential minerals with smart TDS control.',
    specs: [
      'Active Copper + Zinc',
      '12L Antimicrobial Tank',
      '200-2000 ppm Range',
      '24-Month Warranty',
    ],
  },
  {
    id: 'aqua-cr-02',
    name: 'AquaPure Veda Copper + Alkaline RO+UV',
    category: 'Copper RO',
    retailPrice: 20990.0,
    wholesalePrice: 14693.0,
    minTds: 200,
    maxTds: 2000,
    stages: '9-Stage Copper + Alkaline RO+UV',
    capacityLiters: 10.0,
    warrantyMonths: 24,
    rating: 4.8,
    stock: 38,
    description:
      'Combines authentic Ayurvedic copper enrichment with pH 8.5 alkaline mineralization for family immunity.',
    specs: [
      'Copper Charge Tech',
      'pH 8.5 Alkaline Booster',
      'In-Tank UV Sterilization',
      '10L Tank',
    ],
  },
  {
    id: 'aqua-cr-03',
    name: 'AquaPure CopperActive UV+UF Slim',
    category: 'Copper RO',
    retailPrice: 10490.0,
    wholesalePrice: 7343.0,
    minTds: 0,
    maxTds: 350,
    stages: '6-Stage UV+UF+Copper',
    capacityLiters: 8.0,
    warrantyMonths: 12,
    rating: 4.6,
    stock: 48,
    description:
      'Sleek zero-reject-water UV+UF purifier with active copper cartridge designed for municipal supply.',
    specs: [
      'Zero Reject Water',
      'Active Copper Boost',
      '8L Tank',
      'LED Purity Indicator',
    ],
  },
  {
    id: 'aqua-cr-04',
    name: 'AquaPure CopperAura Under-Sink RO',
    category: 'Copper RO',
    retailPrice: 23990.0,
    wholesalePrice: 16793.0,
    minTds: 200,
    maxTds: 2000,
    stages: '7-Stage Under-Sink Copper RO',
    capacityLiters: 8.0,
    warrantyMonths: 24,
    rating: 4.8,
    stock: 20,
    description:
      'Modular under-counter copper-enriched RO purifier with dual-mode brushed brass faucet.',
    specs: [
      'Concealed Installation',
      'Pure Copper Mineralizer',
      '8L Pressure Tank',
      '18L/hr Flow',
    ],
  },
  {
    id: 'aqua-cr-05',
    name: 'AquaPure Royal Copper SS-Tank RO+UV',
    category: 'Copper RO',
    retailPrice: 25490.0,
    wholesalePrice: 17843.0,
    minTds: 250,
    maxTds: 2200,
    stages: '8-Stage Copper RO+UV+SS304',
    capacityLiters: 10.0,
    warrantyMonths: 24,
    rating: 4.9,
    stock: 26,
    description:
      'Dual-goodness purifier featuring active copper cartridge and food-grade SS 304 steel tank.',
    specs: [
      'SS 304 Tank + Copper',
      'Auto Clean Copper Filter',
      'Digital TDS Meter',
      'Up to 2200 ppm',
    ],
  },
  {
    id: 'aqua-cr-06',
    name: 'AquaPure CopperMax Dual-Dispense RO',
    category: 'Copper RO',
    retailPrice: 18490.0,
    wholesalePrice: 12943.0,
    minTds: 200,
    maxTds: 1800,
    stages: '7-Stage Dual Copper/Normal RO',
    capacityLiters: 12.0,
    warrantyMonths: 12,
    rating: 4.7,
    stock: 34,
    description:
      'Dual-tap selector letting you switch effortlessly between copper-enriched and standard RO mineral water.',
    specs: [
      'Copper / Normal Switch',
      '12L Split Tank',
      '75 GPD Booster Pump',
      'Wall & Counter Mount',
    ],
  },
  {
    id: 'aqua-cr-07',
    name: 'AquaPure CopperLife Mini 7L RO+UV',
    category: 'Copper RO',
    retailPrice: 13490.0,
    wholesalePrice: 9443.0,
    minTds: 200,
    maxTds: 1500,
    stages: '6-Stage Compact Copper RO+UV',
    capacityLiters: 7.0,
    warrantyMonths: 12,
    rating: 4.6,
    stock: 58,
    description:
      'Space-efficient 7L copper RO+UV purifier built for studio kitchens and small families.',
    specs: [
      '7L Detachable Tank',
      'Micro-Copper Beads',
      'Auto Membrane Flush',
      'Compact Chassis',
    ],
  },
  {
    id: 'aqua-cr-08',
    name: 'AquaPure CopperBalance NF+UV Purifier',
    category: 'Copper RO',
    retailPrice: 14990.0,
    wholesalePrice: 10493.0,
    minTds: 100,
    maxTds: 600,
    stages: '6-Stage NF+UV+Copper',
    capacityLiters: 9.0,
    warrantyMonths: 12,
    rating: 4.7,
    stock: 40,
    description:
      'Nanofiltration + UV + Copper purifier preserving natural calcium/magnesium at 75% water recovery.',
    specs: [
      'NF + Copper Infusion',
      '75% Recovery Rate',
      '9L Storage',
      'Ideal 100-600 ppm',
    ],
  },
  {
    id: 'aqua-cr-09',
    name: 'AquaPure CopperHot Instant Thermal RO',
    category: 'Copper RO',
    retailPrice: 27990.0,
    wholesalePrice: 19593.0,
    minTds: 200,
    maxTds: 1800,
    stages: '8-Stage Copper RO+UV+Hot',
    capacityLiters: 10.0,
    warrantyMonths: 24,
    rating: 4.8,
    stock: 19,
    description:
      'Serves warm and boiling copper-infused purified water at the touch of a capacitive button.',
    specs: [
      'Hot + Warm + Ambient',
      'Copper Mineral Stage',
      'Child Safety Lock',
      '10L Tank',
    ],
  },
  {
    id: 'aqua-cr-10',
    name: 'AquaPure CopperIon Alkaline Flagship',
    category: 'Copper RO',
    retailPrice: 31990.0,
    wholesalePrice: 22393.0,
    minTds: 150,
    maxTds: 2000,
    stages: '10-Stage Copper + Hydrogen RO',
    capacityLiters: 12.0,
    warrantyMonths: 36,
    rating: 4.9,
    stock: 14,
    description:
      'Premium antioxidant hydrogen + copper RO purifier delivering ORP -250mV mineral-rich hydration.',
    specs: [
      'Copper + Antioxidant',
      '36-Month Warranty',
      'Smart Filter Alerts',
      '12L Steel Tank',
    ],
  },

  // ======================== WATER DISPENSERS (8) ========================
  {
    id: 'aqua-dp-01',
    name: 'AquaPure FrostHot Standing Dispenser',
    category: 'Water Dispensers',
    retailPrice: 12490.0,
    wholesalePrice: 8743.0,
    minTds: 0,
    maxTds: 2000,
    stages: 'Hot, Cold & Normal Taps',
    capacityLiters: 20.0,
    warrantyMonths: 12,
    rating: 4.7,
    stock: 34,
    description:
      'Floor-standing compressor-cooled hot, cold & ambient water dispenser with 18L bottom refrigerator cabinet.',
    specs: [
      'Compressor Cooling',
      'SS 304 Hot/Cold Tanks',
      'Child Hot-Lock',
      'Cooling Cabinet',
    ],
  },
  {
    id: 'aqua-dp-02',
    name: 'AquaPure BottomLoad Pro Dispenser',
    category: 'Water Dispensers',
    retailPrice: 15990.0,
    wholesalePrice: 11193.0,
    minTds: 0,
    maxTds: 2000,
    stages: '3-Tap Bottom Loading',
    capacityLiters: 20.0,
    warrantyMonths: 12,
    rating: 4.8,
    stock: 28,
    description:
      'Ergonomic bottom-loading 20L bottle dispenser eliminating heavy lifting, with silent suction pump.',
    specs: [
      'Zero Heavy Lifting',
      'Empty Bottle Alert',
      '5°C Chilled / 92°C Hot',
      'Brushed Steel Trim',
    ],
  },
  {
    id: 'aqua-dp-03',
    name: 'AquaPure RO-Built-In Office Dispenser',
    category: 'Water Dispensers',
    retailPrice: 29990.0,
    wholesalePrice: 20993.0,
    minTds: 200,
    maxTds: 2000,
    stages: '6-Stage Built-in RO+UV + Chiller',
    capacityLiters: 16.0,
    warrantyMonths: 12,
    rating: 4.9,
    stock: 15,
    description:
      'Bottleless point-of-use office dispenser with integrated RO+UV purification and hot/cold compressor tanks.',
    specs: [
      'No 20L Jars Needed',
      'Built-in 100 GPD RO',
      'Hot + Chilled + Ambient',
      'Direct Plumbing',
    ],
  },
  {
    id: 'aqua-dp-04',
    name: 'AquaPure DeskMini Table-Top Dispenser',
    category: 'Water Dispensers',
    retailPrice: 7990.0,
    wholesalePrice: 5593.0,
    minTds: 0,
    maxTds: 2000,
    stages: 'Hot & Cold Table-Top',
    capacityLiters: 20.0,
    warrantyMonths: 12,
    rating: 4.5,
    stock: 40,
    description:
      'Compact countertop hot & cold dispenser ideal for study rooms, cabins, and studio apartments.',
    specs: [
      'Countertop Size',
      '500W Rapid Heating',
      'Removable Drip Tray',
      'Low Power Standby',
    ],
  },
  {
    id: 'aqua-dp-05',
    name: 'AquaPure SS-40 Industrial Water Cooler',
    category: 'Water Dispensers',
    retailPrice: 36500.0,
    wholesalePrice: 25550.0,
    minTds: 0,
    maxTds: 500,
    stages: 'Dual Faucet Chiller',
    capacityLiters: 40.0,
    warrantyMonths: 12,
    rating: 4.8,
    stock: 14,
    description:
      'Full stainless steel 40L storage water cooler with heavy-duty tropicalized compressor for factories & campuses.',
    specs: [
      '40L/hr Cooling',
      'SS 304 Inner & Outer',
      'Eco R134a Refrigerant',
      '2 Brass Taps',
    ],
  },
  {
    id: 'aqua-dp-06',
    name: 'AquaPure Touchless Sensor Dispenser',
    category: 'Water Dispensers',
    retailPrice: 18990.0,
    wholesalePrice: 13293.0,
    minTds: 0,
    maxTds: 2000,
    stages: 'IR Proximity Touchless',
    capacityLiters: 20.0,
    warrantyMonths: 12,
    rating: 4.7,
    stock: 20,
    description:
      'Hygienic infrared sensor-activated standing dispenser for hospitals and corporate lobbies.',
    specs: [
      'Zero-Touch Dispense',
      'UV Nozzle Sterilization',
      'Hot/Cold/Ambient',
      'Auto Cup Detection',
    ],
  },
  {
    id: 'aqua-dp-07',
    name: 'AquaPure HydroPump USB Jar Dispenser',
    category: 'Water Dispensers',
    retailPrice: 890.0,
    wholesalePrice: 623.0,
    minTds: 0,
    maxTds: 2000,
    stages: 'Rechargeable Jar Pump',
    capacityLiters: 20.0,
    warrantyMonths: 6,
    rating: 4.4,
    stock: 200,
    description:
      'USB-C rechargeable automatic water pump fitting all standard 20L bubble-top cans.',
    specs: [
      '1200mAh Battery',
      '304 SS Spout',
      'Food-Grade Silicone Tube',
      'One-Touch 600ml Mode',
    ],
  },
  {
    id: 'aqua-dp-08',
    name: 'AquaPure Sparkle Soda & Chilled Dispenser',
    category: 'Water Dispensers',
    retailPrice: 38900.0,
    wholesalePrice: 27230.0,
    minTds: 0,
    maxTds: 300,
    stages: 'Chilled + Carbonated + Ambient',
    capacityLiters: 15.0,
    warrantyMonths: 12,
    rating: 4.9,
    stock: 10,
    description:
      'Premium executive pantry dispenser serving chilled sparkling, chilled still, and ambient water.',
    specs: [
      'Ice-Bank Chiller',
      'CO2 Cylinder Bay',
      '15 LPH Sparkling',
      'Drip Drain Line',
    ],
  },

  // ======================== BOOSTER PUMPS (8) ========================
  {
    id: 'aqua-bp-01',
    name: 'AquaPure 75 GPD Copper Winding Booster Pump',
    category: 'Booster Pumps',
    retailPrice: 2190.0,
    wholesalePrice: 1533.0,
    minTds: 0,
    maxTds: 2500,
    stages: '24V DC Diaphragm Pump',
    capacityLiters: 0.0,
    warrantyMonths: 12,
    rating: 4.8,
    stock: 110,
    description:
      '100% pure copper winding 75 GPD RO diaphragm booster pump delivering up to 125 PSI steady head.',
    specs: [
      '24V DC / 1.2A',
      '125 PSI Max Pressure',
      'Self-Priming 2m',
      'Low Vibration Mounts',
    ],
  },
  {
    id: 'aqua-bp-02',
    name: 'AquaPure 100 GPD Heavy-Duty RO Pump',
    category: 'Booster Pumps',
    retailPrice: 2590.0,
    wholesalePrice: 1813.0,
    minTds: 0,
    maxTds: 2500,
    stages: '24V DC 100 GPD',
    capacityLiters: 0.0,
    warrantyMonths: 12,
    rating: 4.8,
    stock: 95,
    description:
      'High-torque 100 GPD booster pump engineered for high-TDS borewell membranes and rapid tank refill.',
    specs: [
      '100 GPD Flow Rate',
      '135 PSI Peak',
      'Thermal Cutoff',
      'Brass/PP Head',
    ],
  },
  {
    id: 'aqua-bp-03',
    name: 'AquaPure 300 GPD Commercial RO Pump',
    category: 'Booster Pumps',
    retailPrice: 5490.0,
    wholesalePrice: 3843.0,
    minTds: 0,
    maxTds: 2500,
    stages: '24V/36V Commercial Pump',
    capacityLiters: 0.0,
    warrantyMonths: 12,
    rating: 4.9,
    stock: 35,
    description:
      'Continuous-duty 300 GPD diaphragm pump built for 25 LPH and 50 LPH commercial RO plants.',
    specs: [
      '300 GPD Capacity',
      '2.8 L/min Open Flow',
      '3/8" Ports',
      'Heavy Duty Bearings',
    ],
  },
  {
    id: 'aqua-bp-04',
    name: 'AquaPure 500 GPD Twin-Head Plant Pump',
    category: 'Booster Pumps',
    retailPrice: 7890.0,
    wholesalePrice: 5523.0,
    minTds: 0,
    maxTds: 2500,
    stages: '36V DC High-Flow',
    capacityLiters: 0.0,
    warrantyMonths: 12,
    rating: 4.7,
    stock: 20,
    description:
      'Industrial-grade 500 GPD pump for 100 LPH water kiosks and commercial kitchen skids.',
    specs: [
      '500 GPD Output',
      '140 PSI Bypass',
      '36V DC / 4A',
      'IP54 Splash Proof',
    ],
  },
  {
    id: 'aqua-bp-05',
    name: 'AquaPure SilentFlow 150 GPD Booster',
    category: 'Booster Pumps',
    retailPrice: 3290.0,
    wholesalePrice: 2303.0,
    minTds: 0,
    maxTds: 2500,
    stages: '24V Whisper Diaphragm',
    capacityLiters: 0.0,
    warrantyMonths: 12,
    rating: 4.6,
    stock: 48,
    description:
      'Acoustic-damped 150 GPD booster pump operating under 42 dB for quiet under-sink installations.',
    specs: [
      '< 42 dB Ultra-Quiet',
      '150 GPD Rating',
      'EPDM Diaphragm',
      'Anti-Vibration Base',
    ],
  },
  {
    id: 'aqua-bp-06',
    name: 'AquaPure Pump + 24V 2.5A SMPS Combo',
    category: 'Booster Pumps',
    retailPrice: 2990.0,
    wholesalePrice: 2093.0,
    minTds: 0,
    maxTds: 2500,
    stages: '100 GPD Pump + Power Supply',
    capacityLiters: 0.0,
    warrantyMonths: 12,
    rating: 4.8,
    stock: 70,
    description:
      'Matched 100 GPD copper booster pump bundled with surge-protected 24V 2.5A SMPS adapter and QC elbows.',
    specs: [
      'Pump + SMPS Bundle',
      '2x 1/4" QC Elbows',
      'Surge Protected',
      'Plug & Play',
    ],
  },
  {
    id: 'aqua-bp-07',
    name: 'AquaPure 200 GPD High-Pressure Borewell Pump',
    category: 'Booster Pumps',
    retailPrice: 4290.0,
    wholesalePrice: 3003.0,
    minTds: 0,
    maxTds: 2500,
    stages: '24V DC 200 GPD',
    capacityLiters: 0.0,
    warrantyMonths: 12,
    rating: 4.8,
    stock: 42,
    description:
      'Reinforced 200 GPD pump crafted for tandem membrane housings and low-inlet-pressure overhead tanks.',
    specs: [
      '200 GPD Output',
      '145 PSI Max Head',
      'Pure Copper Armature',
      'Thermal Overload Guard',
    ],
  },
  {
    id: 'aqua-bp-08',
    name: 'AquaPure 400 GPD Dual-Diaphragm Skid Pump',
    category: 'Booster Pumps',
    retailPrice: 6690.0,
    wholesalePrice: 4683.0,
    minTds: 0,
    maxTds: 2500,
    stages: '36V DC 400 GPD',
    capacityLiters: 0.0,
    warrantyMonths: 12,
    rating: 4.9,
    stock: 26,
    description:
      'Dual-chamber 400 GPD commercial booster pump engineered for uninterrupted cafe and institutional RO skids.',
    specs: [
      '400 GPD Rating',
      '3/8" Brass Ports',
      'Continuous Duty Rated',
      'Low Heat Dissipation',
    ],
  },

  // ======================== FILTERS & SPARES (12) ========================
  {
    id: 'aqua-fs-01',
    name: 'AquaPure Complete 5-Stage Service Filter Kit',
    category: 'Filters & Spares',
    retailPrice: 2490.0,
    wholesalePrice: 1743.0,
    minTds: 0,
    maxTds: 2500,
    stages: 'PP + Pre-Carbon + RO + Post-Carbon + Mineral',
    capacityLiters: 6000.0,
    warrantyMonths: 6,
    rating: 4.9,
    stock: 160,
    description:
      'Annual maintenance kit containing 5-micron spun PP, GAC carbon, 80 GPD RO membrane, post-carbon, and mineral cartridge.',
    specs: [
      '6000L Service Life',
      'Universal Fit',
      'Includes QC Fittings',
      'Teflon Tape Included',
    ],
  },
  {
    id: 'aqua-fs-02',
    name: 'AquaPure 80 GPD High-Rejection RO Membrane',
    category: 'Filters & Spares',
    retailPrice: 1290.0,
    wholesalePrice: 903.0,
    minTds: 200,
    maxTds: 2500,
    stages: 'TFC 0.0001 Micron Membrane',
    capacityLiters: 6000.0,
    warrantyMonths: 6,
    rating: 4.8,
    stock: 190,
    description:
      '97% salt-rejection thin-film composite RO membrane rated for high-TDS borewell water up to 2500 ppm.',
    specs: [
      '97% Salt Rejection',
      'Dry Vacuum Sealed',
      'Standard 1812 Size',
      '0.0001 Micron',
    ],
  },
  {
    id: 'aqua-fs-03',
    name: 'AquaPure Spun Sediment PP 5-Micron (Pack of 4)',
    category: 'Filters & Spares',
    retailPrice: 480.0,
    wholesalePrice: 336.0,
    minTds: 0,
    maxTds: 2500,
    stages: 'Pre-Filter 10" Standard',
    capacityLiters: 4000.0,
    warrantyMonths: 3,
    rating: 4.7,
    stock: 300,
    description:
      'Food-grade polypropylene melt-blown 10-inch sediment cartridges trapping rust, silt, and sand.',
    specs: [
      'Pack of 4 Cartridges',
      '10" x 2.5" Universal',
      '5-Micron Density',
      '120g Heavy Weight',
    ],
  },
  {
    id: 'aqua-fs-04',
    name: 'AquaPure Alkaline + Copper pH Enhancer',
    category: 'Filters & Spares',
    retailPrice: 950.0,
    wholesalePrice: 665.0,
    minTds: 0,
    maxTds: 2500,
    stages: 'Inline Post-RO Mineralizer',
    capacityLiters: 6000.0,
    warrantyMonths: 6,
    rating: 4.8,
    stock: 140,
    description:
      'Raises RO water pH to 8.0-8.5 while adding bio-available calcium, magnesium, and copper ions.',
    specs: [
      'pH 8.5 Balance',
      '1/4" Push-Fit Ports',
      '6000L Capacity',
      'Coconut Shell Carbon',
    ],
  },
  {
    id: 'aqua-fs-05',
    name: 'AquaPure Inline Sediment + Carbon Duo Pack',
    category: 'Filters & Spares',
    retailPrice: 690.0,
    wholesalePrice: 483.0,
    minTds: 0,
    maxTds: 2500,
    stages: 'Inline Pre-RO Pair',
    capacityLiters: 5000.0,
    warrantyMonths: 6,
    rating: 4.6,
    stock: 180,
    description:
      'Matched 10-inch inline sediment and coconut-shell activated carbon cartridges protecting your RO membrane.',
    specs: [
      'Quick-Connect Ready',
      'Chlorine Removal 99%',
      'Leak-Proof Ultrasonic Weld',
      '2-Piece Set',
    ],
  },
  {
    id: 'aqua-fs-06',
    name: 'AquaPure UF Hollow-Fiber Membrane 0.01µm',
    category: 'Filters & Spares',
    retailPrice: 650.0,
    wholesalePrice: 455.0,
    minTds: 0,
    maxTds: 2500,
    stages: 'Ultrafiltration Cartridge',
    capacityLiters: 8000.0,
    warrantyMonths: 6,
    rating: 4.7,
    stock: 130,
    description:
      'PAN hollow-fiber ultrafiltration inline cartridge removing cysts and bacteria without electricity.',
    specs: [
      '0.01 Micron Pores',
      '8000L Life',
      '1/4" Push-Fit',
      'Zero Waste',
    ],
  },
  {
    id: 'aqua-fs-07',
    name: 'AquaPure Anti-Scalant Dosing Balls (1 kg)',
    category: 'Filters & Spares',
    retailPrice: 590.0,
    wholesalePrice: 413.0,
    minTds: 400,
    maxTds: 2500,
    stages: 'Siliphos Scale Inhibitor',
    capacityLiters: 25000.0,
    warrantyMonths: 12,
    rating: 4.5,
    stock: 100,
    description:
      'Food-grade polyphosphate anti-scalant spheres preventing calcium scaling on RO membranes in hard water.',
    specs: [
      '1 kg Refill Pack',
      'Prevents Membrane Choking',
      'Slow-Dissolve Formula',
      'NSF Grade',
    ],
  },
  {
    id: 'aqua-fs-08',
    name: 'AquaPure Heavy-Duty Pre-Filter Housing Bowl',
    category: 'Filters & Spares',
    retailPrice: 550.0,
    wholesalePrice: 385.0,
    minTds: 0,
    maxTds: 2500,
    stages: '10" Transparent Housing + Spanner',
    capacityLiters: 0.0,
    warrantyMonths: 12,
    rating: 4.6,
    stock: 140,
    description:
      'High-pressure virgin polypropylene pre-filter bowl with double O-ring seal, wall bracket, and wrench.',
    specs: [
      'Double O-Ring Seal',
      'Includes Spanner & Bracket',
      '1/4" Brass Thread',
      '125 PSI Tested',
    ],
  },
  {
    id: 'aqua-fs-09',
    name: 'AquaPure 24V 2.5A Waterproof SMPS Power Supply',
    category: 'Filters & Spares',
    retailPrice: 690.0,
    wholesalePrice: 483.0,
    minTds: 0,
    maxTds: 2500,
    stages: '24V DC Adapter',
    capacityLiters: 0.0,
    warrantyMonths: 12,
    rating: 4.7,
    stock: 160,
    description:
      'Moisture-sealed 24V DC 2.5A SMPS power supply compatible with 75/100 GPD RO booster pumps.',
    specs: [
      '110-290V Wide Input',
      'Over-Voltage Protection',
      '24V 2.5A Output',
      '1.5m DC Cord',
    ],
  },
  {
    id: 'aqua-fs-10',
    name: 'AquaPure 24V DC Solenoid Valve (SV) Brass Core',
    category: 'Filters & Spares',
    retailPrice: 390.0,
    wholesalePrice: 273.0,
    minTds: 0,
    maxTds: 2500,
    stages: 'Auto Shut-Off Valve',
    capacityLiters: 0.0,
    warrantyMonths: 6,
    rating: 4.6,
    stock: 220,
    description:
      'Zero-leakage 24V DC solenoid valve with 1/4-inch push-fit ports that stops water flow when tank is full.',
    specs: [
      '1/4" Quick Connect',
      'Copper Coil',
      'Normally Closed',
      '120 PSI Rated',
    ],
  },
  {
    id: 'aqua-fs-11',
    name: 'AquaPure Digital TDS & EC Meter Pen',
    category: 'Filters & Spares',
    retailPrice: 450.0,
    wholesalePrice: 315.0,
    minTds: 0,
    maxTds: 9990,
    stages: '0-9990 ppm Tester',
    capacityLiters: 0.0,
    warrantyMonths: 12,
    rating: 4.8,
    stock: 250,
    description:
      'Factory-calibrated pocket TDS, EC, and temperature meter with titanium alloy probe and hold function.',
    specs: [
      '0-9990 ppm Range',
      '±2% Accuracy',
      'Auto Temp Compensation',
      'Leather Pouch',
    ],
  },
  {
    id: 'aqua-fs-12',
    name: 'AquaPure Quick-Connect Faucet & RO Tubing Kit',
    category: 'Filters & Spares',
    retailPrice: 790.0,
    wholesalePrice: 553.0,
    minTds: 0,
    maxTds: 2500,
    stages: 'Chrome Faucet + 20m Pipe + Elbows',
    capacityLiters: 0.0,
    warrantyMonths: 12,
    rating: 4.8,
    stock: 210,
    description:
      'Complete plumbing spare kit with SS gooseneck faucet, 20m food-grade 1/4" tubing, FR-450, NRV, and QC fittings.',
    specs: [
      'SS 304 Gooseneck Tap',
      '20m NSF 1/4" Tubing',
      'FR-450 + NRV Included',
      'Push-Fit Elbows & Tees',
    ],
  },
];

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

function isAllowedRasterUrl(url, mime = '') {
  if (!url || typeof url !== 'string') return false;
  const clean = url.split('?')[0].toLowerCase();
  if (
    clean.endsWith('.svg') ||
    clean.endsWith('.tif') ||
    clean.endsWith('.tiff') ||
    clean.endsWith('.pdf') ||
    clean.endsWith('.djvu') ||
    clean.endsWith('.webm') ||
    clean.endsWith('.ogv') ||
    clean.endsWith('.gif')
  ) {
    return false;
  }
  if (mime) {
    const m = mime.toLowerCase();
    if (
      m.includes('svg') ||
      m.includes('tiff') ||
      m.includes('pdf') ||
      m.includes('video') ||
      m.includes('audio')
    ) {
      return false;
    }
  }
  return url.startsWith('https://') || url.startsWith('http://');
}

const BLOCKED_KEYWORDS = [
  'djvu',
  'cook_book',
  'cookbook',
  'page1-',
  'farmland',
  'grass_filter',
  'solway',
  'firth',
  'algae',
  'troops',
  'airmen',
  'soldier',
  'army',
  'navy',
  'dvids',
  'military',
  'warfighter',
  'sailors',
  'geograph',
  'garden',
  'river',
  'lake',
  'coastal_waters',
  'portrait',
  'diagram',
  'schematic',
  'chart',
  'logo',
  'flag',
  'stamp',
  'painting',
  'newspaper',
  'book',
  'poster',
  'map',
  'wellcome',
  'engraving',
  '1890',
  '1900',
  '1914',
  '1915',
  'brake_pipe',
  'air_supply_pipe',
  'fireboat',
  'corrosion',
  'deponie',
  'label.jpg',
];

const CATEGORY_KEYWORDS = {
  'RO Purifiers': ['purifier', 'osmosis', 'filter', 'filtration', 'aquaguard', 'eureka', 'kent', 'ro', 'water'],
  'Copper RO': ['copper', 'pitcher', 'carafe', 'jug', 'purifier', 'filter', 'faucet', 'bottle', 'vessel', 'water'],
  'Water Dispensers': ['dispenser', 'cooler', 'watercooler', 'aqua-clara', 'bottom_load', 'vending', 'water'],
  'Booster Pumps': ['pump', 'diaphragm', 'centrifugal', 'impeller', 'motor', 'booster', 'hydraulic'],
  'Filters & Spares': ['cartridge', 'filter', 'faucet', 'tap', 'valve', 'pipe', 'plumbing', 'membrane', 'gauge', 'brass', 'tds'],
};

function scoreRelevance(hit, category) {
  const haystack = `${hit.title || ''} ${hit.url || ''}`.toLowerCase();
  for (const bad of BLOCKED_KEYWORDS) {
    if (haystack.includes(bad)) return -1;
  }
  const keywords = CATEGORY_KEYWORDS[category] || [];
  let score = 0;
  for (const kw of keywords) {
    if (haystack.includes(kw)) score += 2;
  }
  if ((hit.source || '') === 'wikimedia') score += 1;
  return score;
}

async function fetchWikimediaImages(query, limit = 20) {
  const params = new URLSearchParams({
    action: 'query',
    generator: 'search',
    gsrnamespace: '6',
    gsrsearch: query,
    gsrlimit: String(limit),
    prop: 'imageinfo',
    iiprop: 'url|mime|size',
    iiurlwidth: '800',
    format: 'json',
    origin: '*',
  });

  const apiUrl = `https://commons.wikimedia.org/w/api.php?${params.toString()}`;
  const results = [];

  try {
    const res = await fetch(apiUrl, {
      headers: { 'User-Agent': USER_AGENT, Accept: 'application/json' },
      signal: AbortSignal.timeout(8000),
    });
    if (!res.ok) {
      console.warn(`  [Wikimedia] HTTP ${res.status} for "${query}"`);
      return results;
    }
    const data = await res.json();
    const pages = Object.values(data?.query?.pages || {});
    for (const page of pages) {
      const info = page?.imageinfo?.[0];
      if (!info) continue;
      const candidateUrl = info.thumburl || info.url;
      const mime = info.mime || '';
      const width = Number(info.width || 0);
      const height = Number(info.height || 0);
      if (width > 0 && width < 240) continue;
      if (height > 0 && height < 200) continue;
      if (!isAllowedRasterUrl(candidateUrl, mime)) continue;
      results.push({
        url: candidateUrl,
        source: 'wikimedia',
        title: page.title || query,
      });
    }
  } catch (err) {
    console.warn(`  [Wikimedia] Error for "${query}": ${err.message}`);
  }
  return results;
}

async function fetchOpenverseImages(query, limit = 15) {
  const params = new URLSearchParams({
    q: query,
    page_size: String(limit),
  });
  const apiUrl = `https://api.openverse.org/v1/images/?${params.toString()}`;
  const results = [];

  try {
    const res = await fetch(apiUrl, {
      headers: { 'User-Agent': USER_AGENT, Accept: 'application/json' },
      signal: AbortSignal.timeout(8000),
    });
    if (!res.ok) {
      if (res.status !== 429) {
        console.warn(`  [Openverse] HTTP ${res.status} for "${query}"`);
      }
      return results;
    }
    const data = await res.json();
    for (const item of data?.results || []) {
      const candidateUrl = item.thumbnail || item.url;
      const filetype = item.filetype || '';
      const width = Number(item.width || 0);
      if (width > 0 && width < 240) continue;
      if (!isAllowedRasterUrl(candidateUrl, filetype)) continue;
      results.push({
        url: candidateUrl,
        source: 'openverse',
        title: item.title || query,
      });
    }
  } catch (err) {
    console.warn(`  [Openverse] Error for "${query}": ${err.message}`);
  }
  return results;
}

async function verifyImageUrl(url) {
  const headers = {
    'User-Agent': USER_AGENT,
    Accept: 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
  };

  try {
    const headRes = await fetch(url, {
      method: 'HEAD',
      headers,
      redirect: 'follow',
      signal: AbortSignal.timeout(5000),
    });
    if (headRes.status === 200) {
      const ct = (headRes.headers.get('content-type') || '').toLowerCase();
      if (ct.startsWith('image/') && !ct.includes('svg')) {
        return { ok: true, status: 200, contentType: ct, finalUrl: headRes.url };
      }
    }
    if (headRes.status !== 405 && headRes.status !== 403 && headRes.status !== 400) {
      return { ok: false, status: headRes.status, contentType: '' };
    }
  } catch {
    // Fall back to single GET check below
  }

  try {
    const res = await fetch(url, {
      method: 'GET',
      headers,
      redirect: 'follow',
      signal: AbortSignal.timeout(6000),
    });
    const ct = (res.headers.get('content-type') || '').toLowerCase();
    await res.body?.cancel();
    if (res.status === 200 && ct.startsWith('image/') && !ct.includes('svg')) {
      return { ok: true, status: 200, contentType: ct, finalUrl: res.url };
    }
  } catch {
    // Unreachable
  }

  return { ok: false, status: 0, contentType: '' };
}

async function gatherVerifiedImagesForCategory(category, neededCount, globalUsedUrls) {
  const queries = CATEGORY_QUERIES[category] || ['water purifier'];
  const candidates = [];
  const seenCandidates = new Set();

  for (let i = 0; i < queries.length; i++) {
    const query = queries[i];
    console.log(`  Searching Wikimedia & Openverse for "${query}"...`);
    const wikiHits = await fetchWikimediaImages(query, 20);
    // Space out Openverse calls to stay within anonymous rate limits
    const ovHits = i < 2 ? await fetchOpenverseImages(query, 12) : [];
    for (const hit of [...wikiHits, ...ovHits]) {
      const score = scoreRelevance(hit, category);
      if (score < 2) continue;
      if (!seenCandidates.has(hit.url)) {
        seenCandidates.add(hit.url);
        candidates.push({ ...hit, score });
      }
    }
    await sleep(250);
  }

  candidates.sort((a, b) => b.score - a.score);

  const verifiedUnique = [];
  const verifiedFallback = [];
  const batchSize = 4;

  for (let i = 0; i < candidates.length && verifiedUnique.length < neededCount; i += batchSize) {
    const batch = candidates.slice(i, i + batchSize);
    const checks = await Promise.all(
      batch.map(async (c) => ({ candidate: c, check: await verifyImageUrl(c.url) })),
    );
    for (const { candidate, check } of checks) {
      if (!check.ok) continue;
      if (!globalUsedUrls.has(candidate.url) && verifiedUnique.length < neededCount) {
        globalUsedUrls.add(candidate.url);
        verifiedUnique.push({ ...candidate, ...check });
        console.log(
          `    [200 OK] (${verifiedUnique.length}/${neededCount}) [${candidate.source}] ${candidate.url}`,
        );
      } else {
        verifiedFallback.push({ ...candidate, ...check });
      }
    }
    await sleep(120);
  }

  while (verifiedUnique.length < neededCount && verifiedFallback.length > 0) {
    verifiedUnique.push(
      verifiedFallback[verifiedUnique.length % verifiedFallback.length],
    );
  }

  return verifiedUnique;
}

async function main() {
  // Validate product counts match specification
  const counts = {};
  for (const p of PRODUCTS) {
    counts[p.category] = (counts[p.category] || 0) + 1;
  }
  console.log('Product category distribution:', counts);
  for (const [cat, expected] of Object.entries(CATEGORY_TARGETS)) {
    if (counts[cat] !== expected) {
      throw new Error(
        `Category "${cat}" has ${counts[cat]} items, expected ${expected}.`,
      );
    }
  }
  if (PRODUCTS.length !== 52) {
    throw new Error(`Expected 52 products, found ${PRODUCTS.length}.`);
  }

  const globalUsedUrls = new Set();
  const categoryPools = {};

  for (const [category, needed] of Object.entries(CATEGORY_TARGETS)) {
    console.log(`\nFetching & verifying ${needed} images for "${category}"...`);
    const verified = await gatherVerifiedImagesForCategory(
      category,
      needed,
      globalUsedUrls,
    );
    if (verified.length === 0) {
      throw new Error(
        `No verified 200 OK images found for category "${category}".`,
      );
    }
    categoryPools[category] = verified;
  }

  const categoryIndex = {};
  const enrichedProducts = PRODUCTS.map((product) => {
    const idx = categoryIndex[product.category] || 0;
    categoryIndex[product.category] = idx + 1;
    const pool = categoryPools[product.category];
    const picked = pool[idx % pool.length];
    return {
      ...product,
      imageUrl: picked.url,
    };
  });

  // Final strict HTTP verification pass across all 52 products
  console.log('\nRunning final HTTP 200 verification on all 52 product URLs...');
  const cache = new Map();
  let verifiedCount = 0;
  for (const p of enrichedProducts) {
    let check = cache.get(p.imageUrl);
    if (!check) {
      check = await verifyImageUrl(p.imageUrl);
      cache.set(p.imageUrl, check);
      await sleep(80);
    }
    if (!check.ok || check.status !== 200) {
      throw new Error(
        `Final verification failed for ${p.id}: ${p.imageUrl} (status ${check.status})`,
      );
    }
    verifiedCount++;
  }

  await fs.mkdir(path.dirname(OUTPUT_PATH), { recursive: true });
  await fs.writeFile(
    OUTPUT_PATH,
    `${JSON.stringify(enrichedProducts, null, 2)}\n`,
    'utf8',
  );

  console.log(
    `\nSUCCESS: Wrote ${enrichedProducts.length} products (${verifiedCount}/52 HTTP 200 OK verified image URLs) to ${OUTPUT_PATH}`,
  );
}

main().catch((err) => {
  console.error('\nFAILED:', err);
  process.exit(1);
});
