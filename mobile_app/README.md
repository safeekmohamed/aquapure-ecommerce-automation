# AquaPure Mobile App (`mobile_app`)

Flutter mobile application connected to Firebase project `aquapure-16fa3`.

## Features Included
- **Auth & Roles (`firebase_auth` + `cloud_firestore`)**: Email/Password login & signup with `Customer` vs `Dealer` role selector, auto-generated `AQUA-XXXXXX` referral code + bonus wallet, and live Pending Approval banner for unapproved Dealers.
- **Smart Catalog (52 Seeded Items)**: Auto-seeds 52 water purifiers, RO+UV systems, dispensers, booster pumps, filters, and spares into Firestore `products` if empty. Approved Dealers receive 30% lower `wholesalePrice` with minimum bulk qty = 5.
- **Interactive TDS Water Recommender**: Area TDS slider/input + water source filter recommending matching RO/UV/UF purifiers.
- **Cart & Map Checkout**: OpenStreetMap / Geoapify (`flutter_map`) interactive delivery pin picker, Razorpay Test checkout (`razorpay_flutter`), EmailJS & TextBee webhook hooks, and real Firestore `orders` (`ORD-XXXX`) persistence.
- **Orders History & Service Desk**: Live Firestore `StreamBuilder` order stepper (`Placed` -> `Dispatched` -> `Delivered`), Digital Tax Invoice view, and Service Booking form writing to `service_bookings`.

## Run Outside Sandbox
Because `flutter.bat` requires write access to `C:\src\flutter\bin\cache\flutter.bat.lock`, run Flutter commands in your regular terminal:

```powershell
cd c:\dev\AquaPure_Project\mobile_app
flutter create . --platforms=android,ios,web
flutter pub get
flutter run
```
