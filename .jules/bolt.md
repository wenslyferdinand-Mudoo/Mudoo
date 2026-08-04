## 2026-06-28 - [Memoized Single-Pass Categorization]
**Learning:** Redundant O(N) passes in Notifiers or UI for library categorization (genres, artists, languages, styles) created a significant performance bottleneck. Each getter was re-iterating the entire library with expensive string matching, leading to jerky UI performance on large libraries.
**Action:** Consolidate multiple list derivations into a single-pass categorization loop and use a memoized Riverpod provider (`libraryCategorizedProvider`) to ensure the work is only done once when the source data changes.

## 2026-07-09 - [Single-Pass O(N) Search with Pre-computed Fields]
**Learning:** Performing multiple O(N) passes with redundant string transformations (.toLowerCase()) for each category (songs, artists, albums, genres) in a search engine creates a significant CPU bottleneck on large libraries. Pre-computing lowercase versions of metadata during model instantiation and refactoring the search into a single-pass loop with an early-exit strategy dramatically reduces the time to interactive results.
**Action:** Always prefer pre-computed normalized fields for frequently searched/categorized data and use single-pass iteration with early-exit logic for multi-category result sets.

## 2026-07-10 - [RegExp-based Tokenized Language Categorization]
**Learning:** Checking language dictionaries with `string.contains` over combined track metadata leads to both incorrect classifications (e.g. "Soul" being flagged as Creole because it contains the substring "ou") and poor CPU efficiency scaling with both metadata length and dictionary size.
**Action:** Tokenize metadata using a pre-compiled regular expression (`_wordSplitter`) and perform direct Set lookups (`contains`) inside a single-pass loop over the tokens with early exits.

## 2026-07-11 - [Map-Allocation & String-Concatenation Overhead in Categorizer]
**Learning:** Allocating maps locally on every single execution of `normalizeLanguage` created immense GC overhead under heavy loops, and interpolating multiple strings to match style/mood strings in `detectStyle` added unnecessary allocation on the hot path.
**Action:** Lift the local language mapping to a static const class-level map to completely avoid map allocations, and check individual lowercase properties directly in `detectStyle` to completely bypass dynamic string concatenation.
