const { HttpsError } = require("firebase-functions/v2/https");

function requireValue(ok, message, code = "invalid-argument") {
  if (!ok) throw new HttpsError(code, message);
}
function integer(value, min, max) {
  return Number.isInteger(value) && value >= min && value <= max;
}
function validateCart(data) {
  requireValue(data && /^[a-f0-9]{32}$/.test(data.key), "Invalid checkout reference.");
  requireValue(integer(data.days, 1, 30), "Choose 1–30 rental days.");
  const items = data.items;
  requireValue(Array.isArray(items) && items.length > 0 && items.length <= 30, "Choose 1–30 different products.");
  const seen = new Set();
  for (const item of items) {
    requireValue(item && typeof item.id === "string" && /^[A-Za-z0-9_-]{1,64}$/.test(item.id)
      && !seen.has(item.id) && integer(item.quantity, 1, 100000)
      && integer(item.price, 1, 10000000), "Invalid cart item.");
    seen.add(item.id);
  }
}
function quote(item, product) {
  requireValue(product && product.available >= item.quantity, "Insufficient stock for " + item.id, "failed-precondition");
  requireValue(product.price === item.price, "Price changed. Review your cart.", "failed-precondition");
  return { id: item.id, name: product.name, price: product.price, quantity: item.quantity };
}
module.exports = { requireValue, validateCart, quote };
