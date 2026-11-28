Reject coupons with a percentage outside 0 to 100

A support ticket showed an order with a negative total. The coupon
had percent 150. applyCoupon in src/coupon.js accepts any number.

Expected: applyCoupon throws a RangeError when the percentage is not
a number between 0 and 100. Both 0 and 100 are valid. An expired
coupon still returns the amount unchanged, as today.

The expiry check comes first: an expired coupon returns the amount
unchanged even when its percentage is invalid.
