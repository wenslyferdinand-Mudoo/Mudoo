## 2026-06-28 - [Memoized Single-Pass Categorization]
**Learning:** Redundant O(N) passes in Notifiers or UI for library categorization (genres, artists, languages, styles) created a significant performance bottleneck. Each getter was re-iterating the entire library with expensive string matching, leading to jerky UI performance on large libraries.
**Action:** Consolidate multiple list derivations into a single-pass categorization loop and use a memoized Riverpod provider (`libraryCategorizedProvider`) to ensure the work is only done once when the source data changes.

## 2026-06-29 - [Single-Pass Search with Early-Exit]
**Learning:** Multiple `.where().take()` passes over a large library (O(4N)) plus redundant `toLowerCase()` calls on every iteration created significant CPU overhead and high allocation rates during search.
**Action:** Consolidate multiple category filters into a single-pass `for` loop with early-exit conditions (stop when all sections are full). Use pre-computed lowercased fields on the model to eliminate redundant string normalization during the loop.
