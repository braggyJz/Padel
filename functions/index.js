const { onCall } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const { requireValue, validateCart, quote } = require("./domain");
initializeApp();
const db = getFirestore();
const now = () => FieldValue.serverTimestamp();

exports.reserve = onCall(async ({ auth, data }) => {
  requireValue(auth, "Sign in to reserve equipment.", "unauthenticated");
  validateCart(data);
  const rental = db.collection("rentals").doc(auth.uid + "_" + data.key);
  await db.runTransaction(async tx => {
    if ((await tx.get(rental)).exists) return; // Retry after an interrupted response.
    const refs = data.items.map(item => db.collection("equipment").doc(item.id));
    const docs = await tx.getAll(...refs);
    const items = docs.map((doc, i) => quote(data.items[i], doc.data()));
    const total = items.reduce((sum, line) => sum + line.price * line.quantity * data.days, 0);
    items.forEach((line, i) => tx.update(refs[i], {
      available: FieldValue.increment(-line.quantity), out: FieldValue.increment(line.quantity)
    }));
    tx.create(rental, { uid: auth.uid, email: auth.token.email || "", items, days: data.days,
      total, status: "Reserved", created: now() });
  });
  return { id: rental.id };
});

exports.processRental = onCall(async ({ auth, data }) => {
  requireValue(auth?.token.owner === true, "Owner access required.", "permission-denied");
  requireValue(data && typeof data.id === "string" && data.id.length <= 200 && !data.id.includes("/")
    && ["Collected", "Returned"].includes(data.status), "Invalid rental action.");
  const ref = db.collection("rentals").doc(data.id);
  await db.runTransaction(async tx => {
    const rental = (await tx.get(ref)).data();
    requireValue(rental, "Rental missing.", "not-found");
    if (rental.status === data.status) return;
    const returning = data.status === "Returned";
    requireValue(rental.status === (returning ? "Collected" : "Reserved"), "Rental status changed.", "failed-precondition");
    if (returning) {
      const refs = rental.items.map(item => db.collection("equipment").doc(item.id));
      const docs = await tx.getAll(...refs);
      rental.items.forEach((item, i) => {
        requireValue(docs[i].exists && docs[i].get("out") >= item.quantity, "Stock record is inconsistent.", "failed-precondition");
        tx.update(refs[i], { available: FieldValue.increment(item.quantity), out: FieldValue.increment(-item.quantity) });
      });
    }
    tx.update(ref, { status: data.status, updated: now() });
    tx.create(db.collection("events").doc(ref.id + "_" + data.status), {
      rental: ref.id, email: rental.email, type: data.status, total: rental.total,
      units: rental.items.reduce((sum, item) => sum + item.quantity, 0), at: now()
    });
  });
  return { status: data.status };
});
