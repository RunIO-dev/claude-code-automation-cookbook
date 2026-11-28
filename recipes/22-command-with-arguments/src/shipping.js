// Shipping cost in cents. Orders of 50.00 or more ship free.
const FREE_FROM = 5000;
const RATES = { standard: 499, express: 1299 };

export function shippingCost(amount, method = "standard") {
  if (!(method in RATES)) throw new Error(`Unknown method: ${method}`);
  if (amount >= FREE_FROM && method === "standard") return 0;
  return RATES[method];
}
