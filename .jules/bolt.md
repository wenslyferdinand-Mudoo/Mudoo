## 2026-06-28 - [Memoized Single-Pass Categorization]
**Learning:** Redundant O(N) passes in Notifiers or UI for library categorization (genres, artists, languages, styles) created a significant performance bottleneck. Each getter was re-iterating the entire library with expensive string matching, leading to jerky UI performance on large libraries.
**Action:** Consolidate multiple list derivations into a single-pass categorization loop and use a memoized Riverpod provider (`libraryCategorizedProvider`) to ensure the work is only done once when the source data changes.

## 2026-07-09 - [Single-Pass O(N) Search with Pre-computed Fields]
**Learning:** Performing multiple O(N) passes with redundant string transformations (.toLowerCase()) for each category (songs, artists, albums, genres) in a search engine creates a significant CPU bottleneck on large libraries. Pre-computing lowercase versions of metadata during model instantiation and refactoring the search into a single-pass loop with an early-exit strategy dramatically reduces the time to interactive results.
**Action:** Always prefer pre-computed normalized fields for frequently searched/categorized data and use single-pass iteration with early-exit logic for multi-category result sets.

## 2026-07-11 - [On-Demand Helper Indexing vs Hot-Path Categorization]
**Learning:** Performing string splitting, RegExp parsing, lowercase operations, and Set/List allocations during state categorization on a frequently triggered hot path (such as `libraryCategorizedProvider`) introduces significant performance penalties and CPU overhead compared to direct string mapping. Furthermore, altering the structures/keys in such core providers introduces behavioral differences in UI presentation.
**Action:** Isolate intensive normalization and splitting operations (e.g. multi-genre splitting/alias mapping) to designated on-demand helpers (`buildGenreIndex`) requested by tests or specific workflows, and keep core hot-path providers simple and fast.
