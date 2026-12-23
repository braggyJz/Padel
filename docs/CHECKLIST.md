# Requirements checklist

| Course requirement | Implementation | Demonstration |
|---|---|---|
| Sign-up, login and calendar birthdate | Email/password Auth and required Firestore profile | Register, pick a date, sign out and sign in |
| Remember me and recovery | Saved device preference and Firebase reset email | Compare cold launches with the box checked and cleared, then request a reset |
| Categories and equipment | Firestore streams, category chips and product cards | Change category, then return to All gear |
| Text, voice and camera barcode | Text field, Android speech recognition and MobileScanner | Type or speak “Carbon”, then scan PH1001 |
| Multi-product cart and quantity editing | Shared cart with plus, minus, remove and rental days | Reserve two different products |
| Total before submission | Integer daily price × quantity × days | Compare cart price with historical rental total |
| Equipment CRUD and categories | Owner inventory menu and validated editor | Create a category, add equipment, edit and delete it |
| Pricing and available units | Owner editor and atomic server checkout | Change price, reserve available units and check remaining stock |
| Rental and return processing | Reserved → Collected → Returned | Record pickup and return, then check restored stock |
| Specific-date rental/return report | Server event timestamps with a device-local calendar filter | Compare today with a day without activity |
| Firebase and role isolation | Auth, Firestore rules, Admin-issued claims and callable functions | Run the local emulator integration test |
| GitHub history and contributions | Local milestone commits | Push to your course repository and present only actual contributor history |

Labs 1–2 informed widget state, text input, lists and Navigator. Labs 3–4 informed Firestore collection reads, live lists, filtering, CRUD and the order summary. Native Android lab material informed the manifest and permission setup. Verification results and outstanding device checks are recorded in PROJECT_PLAN.md.
