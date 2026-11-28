---
name: component
description: Rules for user interface components in the web package. Use when creating or changing a file under packages/web/src.
user-invocable: false
---
Components in `packages/web` follow these rules:

- One component per file, and the file name is the component name
  in PascalCase: `PriceTag.js`.
- A component is a function that returns an HTML string. It has no
  side effects and reads no global state.
- Every value that comes from a user or from the API goes through
  `escapeHtml` from `src/html.js` before it is put into the string.
- Prices arrive in cents and are shown with `formatPrice` from
  `src/html.js`. Never divide by 100 in a component.
