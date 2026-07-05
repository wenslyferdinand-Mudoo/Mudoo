## 2026-06-28 - [Memoized Single-Pass Categorization]
**Learning:** Redundant O(N) passes in Notifiers or UI for library categorization (genres, artists, languages, styles) created a significant performance bottleneck. Each getter was re-iterating the entire library with expensive string matching, leading to jerky UI performance on large libraries.
**Action:** Consolidate multiple list derivations into a single-pass categorization loop and use a memoized Riverpod provider (`libraryCategorizedProvider`) to ensure the work is only done once when the source data changes.

## 2025-05-15 - [Single-Pass Search with Early Exit]
**Learning:** Performing multiple `where().take()` passes over the entire library for different categories in a unified search creates O(K*N) complexity. This leads to noticeable latency in the search UI as the library grows.
**Action:** Implement a single-pass iteration with early-exit logic that populates all category sets simultaneously. Combine this with pre-computed lowercased metadata fields in the model to avoid redundant string transformations during the search loop.
