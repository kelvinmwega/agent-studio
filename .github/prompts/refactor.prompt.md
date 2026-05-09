---
agent: tech-lead
description: Structured refactoring with safety checks — extract, rename, restructure, or simplify
---

Perform a safe, systematic refactoring. Map all usages of the affected code, verify test coverage exists (write tests first if not), run baseline type-check and tests, then apply changes one step at a time with verification after each. Types: Extract (component/function/hook), Rename, Move, Simplify, Split, Merge, Replace. Never refactor and add features in the same commit. Never refactor without tests. Commit after each successful step.
