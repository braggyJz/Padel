const { test } = require("node:test");
const assert = require("node:assert/strict");
const { validateCart, quote } = require("./domain");
const item = {id:"PH1001",quantity:2,price:1500};
const cart = {key:"0".repeat(32),days:3,items:[item]};
test("valid multi-day order", () => validateCart(cart));
test("rejects duplicate lines and invalid quantities", () => {
  assert.throws(() => validateCart({...cart,items:[item,item]}));
  for (const quantity of [0,-1,1.5]) assert.throws(() => validateCart({...cart,items:[{...item,quantity}]}));
});
test("checks availability and quoted price", () => {
  assert.throws(() => quote(item,{available:1,price:1500}));
  assert.throws(() => quote(item,{available:2,price:1501}));
  assert.equal(quote(item,{available:2,price:1500,name:"Racket"}).name,"Racket");
});
