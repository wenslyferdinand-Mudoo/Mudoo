---
description: Stabilize Flutter environment after analysis or code generation
---

# Mudoo Development Pipeline

Purpose: Stabilize Flutter environment after analysis or code generation.

## Execution Order

1. **flutter analyze** - Stop if errors detected
2. **dart format .** - Format all Dart files
3. **flutter clean** - Clean build artifacts
4. **flutter pub get** - Get dependencies
5. **dart run build_runner build --delete-conflicting-outputs** (only if build_runner detected)
6. **flutter run** - Quick build validation

## Preflight Checks

- [ ] pubspec.lock exists
- [ ] assets accessible
- [ ] dependency conflicts absent

## Triggers

- After code generation
- After dependency updates
- After major refactoring
- Manually via IDE

## Output

✅ Mudoo environment ready

## Notes

Extends existing build scripts (BUILD.bat, build_simple.bat, build_clean.ps1) with additional validation steps.
