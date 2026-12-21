# Project rules
- C++17 project. Build with .\build.ps1
- After any code change, run .\test.ps1 to build and test upload and download (compares SHA-256 hashes).
- Never commit or push directly to main. Create a branch: feature/<short-name> or fix/<short-name>.
- Keep changes limited to the task. No unrelated refactoring.
- Do not commit build output or files in storage.
- If the build or a test fails, stop and tell me. Do not push.
- Never force push, and never merge a PR.
