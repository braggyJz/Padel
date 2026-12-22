# PadelHub

An Android app for renting padel equipment at a single facility. Players browse the catalog, reserve gear at a daily rate in EGP, and track their rentals. Facility owners manage inventory, record pickups and returns, and review daily transactions.

Built with Flutter (Material 3), Firebase Authentication, Cloud Firestore and Cloud Functions for the Mobile Computing course.

## Features

**Players**
- Sign up and log in with email and password, with *Remember me* and password recovery by email
- Birthdate chosen from a calendar picker on first sign-in
- Browse equipment by category (Rackets, Balls, Shoes, Bags, Accessories)
- Search by text, by voice, or by scanning a barcode with the camera
- Live prices and stock, with an *Out of stock* state
- Multi-item rental cart with quantity and rental-days controls (1-30 days) and a live total before submitting
- *My rentals* history with status tracking: Reserved, Collected, Returned

**Facility owners**
- Create equipment categories (duplicates are rejected)
- Add, edit and delete equipment, including daily price and stock
- Record pickups and returns for each rental
- Daily transaction report for any calendar date

## Tech stack

| Layer | Technology |
|---|---|
| App | Flutter, Dart, Material 3 |
| Auth | Firebase Authentication with custom claims for the owner role |
| Database | Cloud Firestore (real-time streams) |
| Backend logic | Cloud Functions (Node.js): atomic checkout and rental processing |
| Device features | `speech_to_text` (voice search), `mobile_scanner` (barcode scanning) |

## How it works

- **Atomic checkout.** Reserving a cart runs in a single Firestore transaction. Either every item is reserved or nothing changes, and simultaneous checkouts of the last unit are handled safely.
- **Idempotent retries.** Each cart carries a unique key, so retrying after a network drop never double-books.
- **Exact money.** Prices are stored in integer piastres to avoid floating-point rounding errors.
- **Server-controlled data.** Players cannot write prices, stock, rentals or events directly. Checkout, pickup and return go through callable Cloud Functions.
- **Role security.** The owner role is a custom claim granted only through the Firebase Admin SDK. Firestore rules limit catalog writes to owners and rental reads to the renting player or an owner.

## Project structure

```
lib/
  main.dart            App entry, Firebase initialisation
  home.dart            Navigation shell and cart badge
  auth/                Login, registration, session and profile gate
  catalog/             Catalog, category filters, text/voice/barcode search
  rentals/             Cart, checkout, rental history and reports
  owner/               Inventory and category management
  core/                Theme and shared UI helpers
functions/             Cloud Functions (reserve, processRental) and admin CLI
firestore.rules        Firestore security rules
assets/gear/           Bundled product images
docs/                  Printable demo barcode (PH1001.svg)
```

### Firestore collections

| Collection | Purpose |
|---|---|
| `profiles` | One document per user with the required birthdate |
| `categories` | Equipment categories |
| `equipment` | Items keyed by barcode ID (for example `PH1001`) with daily price, available and out counts, and image |
| `rentals` | Reservations with line items, days, total and status |
| `events` | Timestamped Collected and Returned entries behind the daily reports |

## Getting started

### Prerequisites

- Flutter 3.50.4 (Dart 3.14.4)
- Android Studio with the Android SDK, and an emulator or a connected device
- Node.js 22 and JDK 21

### Run locally with the Firebase emulators

```powershell
flutter pub get
npm --prefix functions ci
npx --yes firebase-tools@14.27.0 emulators:start --only auth,firestore,functions --project demo-padelhub
```

Keep the emulators running. In a second terminal:

```powershell
$env:GCLOUD_PROJECT = 'demo-padelhub'
$env:FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080'
$env:FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099'
node functions/admin.js seed
flutter run --dart-define=EMULATORS=true
```

To create an owner account, register a second user in the app, copy its UID from the local Auth emulator at http://127.0.0.1:4000/auth, then run:

```powershell
node functions/admin.js owner OWNER_UID
```

Sign out and back in to refresh the role. Seeding is safe to repeat and keeps existing inventory.

**Physical Android device.** Forward the emulator ports with `adb reverse tcp:9099 tcp:9099`, `adb reverse tcp:8080 tcp:8080` and `adb reverse tcp:5001 tcp:5001`, then add `--dart-define=EMULATOR_HOST=127.0.0.1` to the run command. Allow microphone and camera access, and try barcode search with [docs/PH1001.svg](docs/PH1001.svg).

### Connect a hosted Firebase project

1. Create a Firebase project, enable Email/Password authentication, and create a Cloud Firestore database. Functions deployment requires the Blaze plan. Register the Android package `edu.padelhub.padelhub`.
2. Copy `firebase.example.json` to `firebase.local.json` and fill in your project's values from the Android `google-services.json`. Keep this file out of version control.
3. Deploy rules and functions:
   ```powershell
   npx --yes firebase-tools@14.27.0 login
   npx --yes firebase-tools@14.27.0 deploy --only firestore:rules,functions --project YOUR_PROJECT_ID
   ```
4. Set `GCLOUD_PROJECT` to your project ID, authenticate with Application Default Credentials (`gcloud auth application-default login`), then run `node functions/admin.js seed`. Register the owner through the app and promote them with `node functions/admin.js owner OWNER_UID`.
5. Run the app with `flutter run --dart-define-from-file=firebase.local.json`.

Never commit service account files or `firebase.local.json`.

## Team

Developed by a five-member student team for the Mobile Computing course.
