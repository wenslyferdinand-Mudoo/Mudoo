## 2026-06-28 - [Memoized Single-Pass Categorization]
**Learning:** Redundant O(N) passes in Notifiers or UI for library categorization (genres, artists, languages, styles) created a significant performance bottleneck. Each getter was re-iterating the entire library with expensive string matching, leading to jerky UI performance on large libraries.
**Action:** Consolidate multiple list derivations into a single-pass categorization loop and use a memoized Riverpod provider (`libraryCategorizedProvider`) to ensure the work is only done once when the source data changes.

## 2026-06-29 - [Optimized Single-Pass Instant Search]
**Learning:** Performing multiple full-list iterations (O(4N)) in `SearchEngine.search` and redundant string operations (`toLowerCase`, `contains`) on multiple fields for every track created significant UI latency as the library grew. Pre-computing a unified search string and implementing a single-pass loop with an early-exit strategy dramatically improves search responsiveness and battery efficiency.
**Action:** Always leverage pre-computed, normalized metadata (`searchString`) for O(N) filtering and consolidate multiple collection passes into a single loop with threshold-based early breaks when result limits are reached.
