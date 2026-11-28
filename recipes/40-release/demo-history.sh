#!/usr/bin/env bash
# Gives the demo shop a history to release: a tag v1.2.0 and four
# commits after it. Run it once in a fresh copy of this folder that
# is its own git repository:
#   cp -r recipes/40-release /tmp/release-demo && cd /tmp/release-demo
#   git init -q -b main . && ./demo-history.sh
set -eu
g() { git -c user.name=demo -c user.email=demo@example.com "$@"; }
g add -A
g commit -q -m "Shop 1.2.0"
g tag -a v1.2.0 -m "v1.2.0"

cat > src/coupon.js <<'EOF'
// A coupon is { code, percent, expires } with expires as YYYY-MM-DD.

export function isValid(coupon, today) {
  return coupon.expires >= today;
}

export function applyCoupon(amount, coupon, today) {
  if (!isValid(coupon, today)) return amount;
  const { percent } = coupon;
  const inRange = percent >= 0 && percent <= 100;
  if (typeof percent !== "number" || !inRange) {
    throw new RangeError(`Invalid percent: ${percent}`);
  }
  return Math.round(amount * (1 - percent / 100));
}
EOF
g commit -q -am "fix: reject coupons with a percentage outside 0 to 100"

cat >> src/cart.js <<'EOF'

export function removeItem(cart, sku) {
  const index = cart.findIndex((l) => l.sku === sku);
  if (index >= 0) cart.splice(index, 1);
  return cart;
}
EOF
g commit -q -am "feat: remove a line from the cart"

cat >> test/cart.test.js <<'EOF'

test("removeItem takes the line out", async () => {
  const { removeItem } = await import("../src/cart.js");
  const cart = [{ sku: "A", price: 100, qty: 1 }];
  assert.deepEqual(removeItem(cart, "A"), []);
});
EOF
g commit -q -am "test: cover removeItem"

sed -i.bak 's/FREE_FROM/FREE_SHIPPING_FROM/' src/shipping.js
rm -f src/shipping.js.bak
g commit -q -am "refactor: clearer name for the free shipping limit"
git log --oneline
