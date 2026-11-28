import { test } from "node:test";
import assert from "node:assert/strict";
import { withTax } from "../src/price.js";

test("adds tax and rounds to whole cents", () => {
  assert.equal(withTax(1000, 0.19), 1190);
  assert.equal(withTax(999, 0.07), 1069);
});
