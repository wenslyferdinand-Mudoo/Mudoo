## 2026-06-28 - [Memoized Single-Pass Categorization]
**Learning:** Redundant O(N) passes in Notifiers or UI for library categorization (genres, artists, languages, styles) created a significant performance bottleneck. Each getter was re-iterating the entire library with expensive string matching, leading to jerky UI performance on large libraries.
**Action:** Consolidate multiple list derivations into a single-pass categorization loop and use a memoized Riverpod provider (`libraryCategorizedProvider`) to ensure the work is only done once when the source data changes.

## 2026-07-09 - [Single-Pass O(N) Search with Pre-computed Fields]
**Learning:** Performing multiple O(N) passes with redundant string transformations (.toLowerCase()) for each category (songs, artists, albums, genres) in a search engine creates a significant CPU bottleneck on large libraries. Pre-computing lowercase versions of metadata during model instantiation and refactoring the search into a single-pass loop with an early-exit strategy dramatically reduces the time to interactive results.
**Action:** Always prefer pre-computed normalized fields for frequently searched/categorized data and use single-pass iteration with early-exit logic for multi-category result sets.

## 2026-07-22 - [Tokenized Set Lookups for Language Detection]
**Learning:** Iterating over large dictionaries of keywords for every track to perform substring matching (`contains`) creates a massive $O(D \cdot S)$ CPU bottleneck where $D$ is the dictionary size and $S$ is the metadata string length. Substring matching also leads to false positives (e.g., "mi" matching "middle").
**Action:** Tokenize metadata strings into a `Set` once per track using a Unicode-aware `RegExp` and use $O(1)$ `Set.contains` lookups against the dictionaries. This simultaneously improves performance and accuracy.
