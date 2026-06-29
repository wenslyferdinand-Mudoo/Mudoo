## 2025-05-14 - [Path Traversal in ArtworkRepository]
**Vulnerability:** The `ArtworkRepository` allowed arbitrary file deletion and potential arbitrary file writes via path traversal in `deleteArtwork` and `saveArtwork` because paths were not validated against the designated storage directory.
**Learning:** File management repositories that accept paths or extensions as parameters must explicitly verify that the resulting file operations are restricted to the intended sandbox directory.
**Prevention:** Always use `path.isWithin` to validate paths before deletion and sanitize/whitelist extensions before file creation.

## 2024-05-23 - [Path Traversal in EnrichmentApplierService]
**Vulnerability:** The `EnrichmentApplierService.downloadCover` method used `trackId` directly in a file path, allowing potential arbitrary file writes via path traversal if `trackId` was manipulated to include directory separators.
**Learning:** Even backend-to-backend services that receive identifiers (like `trackId`) from external sources or other modules must treat these identifiers as untrusted when using them in file system operations.
**Prevention:** Sanitize all identifiers used in file paths by removing or replacing directory separators and validate the final destination path using `path.isWithin`.
