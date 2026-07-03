## 2026-06-28 - [Memoized Single-Pass Categorization]
**Learning:** Redundant O(N) passes in Notifiers or UI for library categorization (genres, artists, languages, styles) created a significant performance bottleneck. Each getter was re-iterating the entire library with expensive string matching, leading to jerky UI performance on large libraries.
**Action:** Consolidate multiple list derivations into a single-pass categorization loop and use a memoized Riverpod provider (`libraryCategorizedProvider`) to ensure the work is only done once when the source data changes.

## 2026-06-28 - [Single-Pass Search with Early Exit]
**Learning:** O(N) multi-pass iterations with heavy string operations (like `toLowerCase()`) in core services like Search create a massive cumulative overhead. The previous implementation performed 4+ full passes over the library for every query.
**Action:** Leverage pre-computed normalized `searchString` in models to eliminate redundant allocations. Use a single-pass loop for multi-category results and implement early-exit logic to stop processing once result limits are reached.
