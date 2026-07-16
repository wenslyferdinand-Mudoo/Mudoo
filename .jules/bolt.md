## 2026-06-28 - [Memoized Single-Pass Categorization]
**Learning:** Redundant O(N) passes in Notifiers or UI for library categorization (genres, artists, languages, styles) created a significant performance bottleneck. Each getter was re-iterating the entire library with expensive string matching, leading to jerky UI performance on large libraries.
**Action:** Consolidate multiple list derivations into a single-pass categorization loop and use a memoized Riverpod provider (`libraryCategorizedProvider`) to ensure the work is only done once when the source data changes.

## 2026-07-09 - [Single-Pass O(N) Search with Pre-computed Fields]
**Learning:** Performing multiple O(N) passes with redundant string transformations (.toLowerCase()) for each category (songs, artists, albums, genres) in a search engine creates a significant CPU bottleneck on large libraries. Pre-computing lowercase versions of metadata during model instantiation and refactoring the search into a single-pass loop with an early-exit strategy dramatically reduces the time to interactive results.
**Action:** Always prefer pre-computed normalized fields for frequently searched/categorized data and use single-pass iteration with early-exit logic for multi-category result sets.

## 2026-07-16 - [Tokenized Language Detection with Early Exit]
**Learning:** Naive substring matching with `String.contains()` in language detection logic creates both a performance bottleneck ((N_{words} \times L_{string})$) and a correctness issue (false positives like 'ou' in 'Soul'). Tokenizing the metadata once and using hash-set lookups with an early exit for priority matches (Creole) significantly improves efficiency and accuracy.
**Action:** Use pre-compiled RegEx for tokenization and prefer hash-set lookups (`contains` on a `Set`) over substring searches to avoid false positives and reduce computational complexity.
