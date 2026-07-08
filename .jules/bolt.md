## 2026-06-28 - [Memoized Single-Pass Categorization]
**Learning:** Redundant O(N) passes in Notifiers or UI for library categorization (genres, artists, languages, styles) created a significant performance bottleneck. Each getter was re-iterating the entire library with expensive string matching, leading to jerky UI performance on large libraries.
**Action:** Consolidate multiple list derivations into a single-pass categorization loop and use a memoized Riverpod provider (`libraryCategorizedProvider`) to ensure the work is only done once when the source data changes.

## 2026-06-29 - [Optimized Unified Search & Metadata Memoization]
**Learning:** Multiple O(N) passes over the track library during search (one for each category: songs, artists, albums, genres) and redundant string normalization (.toLowerCase()) in hot paths created significant CPU overhead.
**Action:** Implemented single-pass O(N) search with early-exit logic (stopping when category limits are reached) and added pre-computed lowercased metadata fields to the `AudioTrack` model to eliminate runtime string transformations.
