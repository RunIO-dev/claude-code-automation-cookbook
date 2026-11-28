Add a JSDoc comment to every exported function in the file that has
none.

- Use `@param` with a type for each parameter and `@returns` with a
  type. Take the types from how the code uses the values.
- Amounts of money are integers in cents. Say so in the description
  of the parameter.
- One sentence of description per function. Describe what the caller
  gets, not how the function works.
- Change nothing else: no code, no formatting, no existing comment.

When you are done, answer with one line: the number of comments you
added.
