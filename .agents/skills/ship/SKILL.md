---
name: ship
description: Implement a task, test it and raise a PR. Use only when the user runs /ship.
---

Implement the task given by the user.

1. Check the working tree. If there are unrelated uncommitted changes, stop and ask.
2. Switch to main and pull the latest code.
3. Explain your plan in a few lines and wait for my OK.
4. Create a feature/ or fix/ branch.
5. Make the change, build, and test as described in AGENTS.md. Remove test files.
6. Commit, push the branch, and raise a PR to main with gh. Describe the changes, the tests run, and anything not tested.
7. Stop. Do not merge.
