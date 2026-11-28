---
name: money
description: Rules for money in this codebase - prices, totals, discounts, tax, rounding and currency formatting. Use before writing or changing any code that calculates, stores, splits or displays an amount of money.
user-invocable: false
---
Money in this project follows these rules. They apply to every
calculation and every display of an amount.

- An amount is an integer number of cents. Never a float, and never
  a string, inside the code.
- Variables and fields that hold cents end in `Cents` or `_cents`.
- Percentages (discount, tax) are applied with
  `Math.round(amountCents * percent / 100)`. Round once, at the end
  of a calculation, not after every step.
- When an amount is split into parts, the parts must add up to the
  amount exactly. Give the remainder cents to the first parts.
- Only the display layer converts to a string, with `formatPrice`.
  Never divide by 100 anywhere else.
- Tests for money code include an amount that does not divide
  evenly, such as 1001 cents.
