import { test } from "node:test";
import assert from "node:assert/strict";
import { addItem, subtotal } from "../src/cart.js";

test("addItem merges lines with the same sku", () => {
  const cart = addItem(addItem([], "A1", 1000), "A1", 1000, 2);
  assert.equal(cart.length, 1);
  assert.equal(cart[0].qty, 3);
});

test("subtotal multiplies price by quantity", () => {
  assert.equal(subtotal([{ sku: "A1", price: 1000, qty: 3 }]), 3000);
});
