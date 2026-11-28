---
name: add-test
description: Adds tests for one source file. Takes the file and, optionally, the behavior to focus on.
argument-hint: "<source-file> [what to focus on]"
arguments: [file, focus]
disable-model-invocation: true
allowed-tools: Bash(node --test *)
---
Add tests for `$file`.

Focus: $focus

If the focus line above is empty, cover the whole file: the normal
case, the edge cases and the error cases of every exported function.

Rules:

- If `$file` does not exist, say so and stop. Do not guess another
  file.
- The test file is `test/<name>.test.js`, where `<name>` is the name
  of the source file without its extension. Add to it if it exists.
- Use `node:test` and `node:assert/strict`, as the existing tests do.
- Do not change `$file`. If a test shows a bug, keep the failing test
  and report the bug.
- Run `node --test` when you are done.

Finish with the names of the tests you added and the test result.
