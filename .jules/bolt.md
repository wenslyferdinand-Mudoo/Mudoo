## 2026-06-28 - [Memoized Single-Pass Categorization]
**Learning:** Redundant O(N) passes in Notifiers or UI for library categorization (genres, artists, languages, styles) created a significant performance bottleneck. Each getter was re-iterating the entire library with expensive string matching, leading to jerky UI performance on large libraries.
**Action:** Consolidate multiple list derivations into a single-pass categorization loop and use a memoized Riverpod provider (`libraryCategorizedProvider`) to ensure the work is only done once when the source data changes.

## 2026-07-01 - [Single-Pass Search Optimization]
**Learning:** The unified search engine was performing $O(4N)$ iterations over the track library (filtering for songs, artists, albums, and genres separately), each with expensive $O(M)$ string transformations and contains checks.
**Action:** Implemented a single-pass loop in `SearchEngine.search` that collects all category results simultaneously. Leveraged pre-computed, lowercased `searchString` in `AudioTrack` (including genre) to eliminate redundant allocations and $O(M)$ transformations during search. Added early-exit logic to break the loop once all category limits are reached.
