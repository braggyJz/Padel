# PadelHub implementation plan

Android Flutter app for one university facility. Prices are EGP per day. Checkout reserves all selected equipment together. Owners record pickup and return.

- [x] Read the course PDF and inspect lab slides (especially Labs 1–4).
- [x] Bootstrap Android, initialize Git, and configure real Firebase integration.
- [x] Implement identity, catalog and device search, cart and rental submission.
- [x] Implement owner inventory, categories, processing and date reports.
- [x] Exercise analysis, tests and Android build. Record exact verification limits.
- [x] Deliver demo inventory, setup instructions, rubric checklist and presentation guide.

## Verification record

- Flutter 3.50.4, Dart 3.14.4. `flutter analyze` passed with no issues, and both unit/widget tests in `test/widget_test.dart` passed.
- Three Node unit tests (`npm.cmd --prefix functions test`) passed for cart validation, duplicate lines and stock/price checks.
- Local Auth + Firestore + Functions integration test (`node --test functions/emulator.test.js`) passed. It verified owner catalog writes, player restrictions, private rentals, all-or-nothing rollback, simultaneous checkout of the last unit, checkout replay, pickup, return replay, outstanding-stock deletion protection and event counts.
- Demo seeding (`node functions/admin.js seed`) succeeded on the local suite (Firebase CLI 14.27.0, host Node 26.13.1; deployment targets Node 22).
- Full Android UI integration walkthrough (`integration_test/player_test.dart` on `emulator-5554`) passed for both player and owner roles: registration, calendar birthdate gate, category filtering, text search, multi-product cart, quantity editing, pre-submission total calculation, checkout, rental history, password reset request, Remember me login, category creation, equipment add/edit/delete, pickup/return processing and date-filtered transaction reports.
- Android debug APK build (`flutter build apk --debug --dart-define=EMULATORS=true`) succeeded.
- Verification limits: live physical microphone speech recognition, live camera barcode decoding, and hosted delivery of password recovery emails require a physical device / hosted Firebase project.
