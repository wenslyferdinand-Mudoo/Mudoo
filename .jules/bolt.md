## 2026-06-28 - [Memoized Single-Pass Categorization]
**Learning:** Redundant O(N) passes in Notifiers or UI for library categorization (genres, artists, languages, styles) created a significant performance bottleneck. Each getter was re-iterating the entire library with expensive string matching, leading to jerky UI performance on large libraries.
**Action:** Consolidate multiple list derivations into a single-pass categorization loop and use a memoized Riverpod provider (`libraryCategorizedProvider`) to ensure the work is only done once when the source data changes.

## 2026-07-09 - [Single-Pass O(N) Search with Pre-computed Fields]
**Learning:** Performing multiple O(N) passes with redundant string transformations (.toLowerCase()) for each category (songs, artists, albums, genres) in a search engine creates a significant CPU bottleneck on large libraries. Pre-computing lowercase versions of metadata during model instantiation and refactoring the search into a single-pass loop with an early-exit strategy dramatically reduces the time to interactive results.
**Action:** Always prefer pre-computed normalized fields for frequently searched/categorized data and use single-pass iteration with early-exit logic for multi-category result sets.

## 2026-07-10 - [RegExp-based Tokenized Language Categorization]
**Learning:** Checking language dictionaries with `string.contains` over combined track metadata leads to both incorrect classifications (e.g. "Soul" being flagged as Creole because it contains the substring "ou") and poor CPU efficiency scaling with both metadata length and dictionary size.
**Action:** Tokenize metadata using a pre-compiled regular expression (`_wordSplitter`) and perform direct Set lookups (`contains`) inside a single-pass loop over the tokens with early exits.

## 2026-07-11 - [O(N) to O(1) Database Query Complexity in Recommendation Candidate Scoring]
**Learning:** Querying the database sequentially inside a candidate track loop (the N+1 query problem) creates an immense CPU and asynchronous/awaited microtask scheduling bottleneck. When all candidate track records are already fetched and present in the loop context as map objects, we can compute metrics synchronously in-memory, completely bypassing database accesses.
**Action:** Always prefer synchronous, in-memory computation of scores/attributes using pre-fetched track/media maps rather than executing nested asynchronous database queries inside candidate loops.

## 2026-07-12 - [O(log N) Binary Search for High-Frequency Lyric Sync Lookups]
**Learning:** `Lyrics.activeIndexAt` and `Lyrics.activeLineAt` were executing linear scans (O(N)) across all timestamped lyric lines. Because `activeLyricIndexProvider` executes this method on every audio player playback tick (~50-100ms interval) during track playback, O(N) linear scanning introduces cumulative CPU cycles and battery drain, especially on tracks with hundreds of timed lyric lines.
**Action:** Replace linear scans with an O(log N) binary search and O(1) boundary fast paths (`positionMs < first` and `positionMs >= last`). Have `activeLineAt` delegate directly to `activeIndexAt` to keep lookup logic consolidated and fast.
