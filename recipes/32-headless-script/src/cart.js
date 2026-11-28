// A cart is a list of lines: { sku, price, qty }. Prices are in cents.

export function addItem(cart, sku, price, qty = 1) {
  const line = cart.find((l) => l.sku === sku);
  if (line) {
    line.qty += qty;
    return cart;
  }
  cart.push({ sku, price, qty });
  return cart;
}

export function subtotal(cart) {
  return cart.reduce((sum, l) => sum + l.price * l.qty, 0);
}
