// A coupon is { code, percent, expires } with expires as YYYY-MM-DD.

export function isValid(coupon, today) {
  return coupon.expires >= today;
}

export function applyCoupon(amount, coupon, today) {
  if (!isValid(coupon, today)) return amount;
  return Math.round(amount * (1 - coupon.percent / 100));
}
