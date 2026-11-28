import { subtotal } from "./cart.js";
import { applyCoupon } from "./coupon.js";
import { shippingCost } from "./shipping.js";

export function orderTotal(cart, { coupon, method, today }) {
  let amount = subtotal(cart);
  if (coupon) amount = applyCoupon(amount, coupon, today);
  return amount + shippingCost(amount, method);
}
