---
description: Maintain code quality automatically
---

# Mudoo Code Health

Purpose: Maintain code quality automatically.

## Commands

1. **flutter analyze** - Static analysis
2. **dart fix --apply** - Apply automated fixes
3. **flutter analyze** - Re-analyze after fixes

## Detection

- Unused imports
- Deprecated APIs
- Lint violations
- Potential bugs

## Triggers

- Before commits
- After code changes
- Nightly maintenance
- Manually via IDE

## Output

📊 Code health report with fixes applied

## Notes

Safe to run multiple times. Only applies automated fixes, never breaks functionality.
