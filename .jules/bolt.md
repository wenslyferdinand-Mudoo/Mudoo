## 2026-06-28 - [Memoized Single-Pass Categorization]
**Learning:** Redundant O(N) passes in Notifiers or UI for library categorization (genres, artists, languages, styles) created a significant performance bottleneck. Each getter was re-iterating the entire library with expensive string matching, leading to jerky UI performance on large libraries.
**Action:** Consolidate multiple list derivations into a single-pass categorization loop and use a memoized Riverpod provider (`libraryCategorizedProvider`) to ensure the work is only done once when the source data changes.

## 2026-07-09 - [Single-Pass O(N) Search with Pre-computed Fields]
**Learning:** Performing multiple O(N) passes with redundant string transformations (.toLowerCase()) for each category (songs, artists, albums, genres) in a search engine creates a significant CPU bottleneck on large libraries. Pre-computing lowercase versions of metadata during model instantiation and refactoring the search into a single-pass loop with an early-exit strategy dramatically reduces the time to interactive results.
**Action:** Always prefer pre-computed normalized fields for frequently searched/categorized data and use single-pass iteration with early-exit logic for multi-category result sets.

## 2026-07-14 - [Tokenized Whole-Word Language Detection]
**Learning:** Substring matching (`String.contains`) for language detection creates an $O(N \times M)$ bottleneck and causes false positives (e.g., 'ou' in 'soul'). Using a pre-compiled `RegExp` for tokenization followed by a single-pass loop over words with early exits provides a ~45% speedup and eliminates accuracy errors.
**Action:** Use tokenization and whole-word matching (Set lookups) for metadata analysis to ensure both performance and accuracy.
