#!/usr/bin/env python3
"""Validate diagnostic SQL fixtures with Python's isolated SQLite engine.

This does not exercise sqflite or production databases. It verifies that each
fixture is valid SQLite, has its declared user_version, and that a read-only
SQLite connection rejects writes without changing the database file.
"""
from __future__ import annotations

import hashlib
import sqlite3
import tempfile
from pathlib import Path

FIXTURE_DIR = Path(__file__).resolve().parent

EXPECTED = {
    "canonical_v2_signature.sql": {
        "version": 2,
        "tables": {"tracks", "playlists"},
        "track_columns": {
            "id", "path", "title", "duration_ms", "file_hash",
            "date_added", "date_modified", "cover_art_path",
        },
    },
    "dao_migration_v1_signature.sql": {
        "version": 1,
        "tables": {"tracks", "playlists"},
        "track_columns": {
            "id", "path", "title", "duration_ms", "album_art_path",
            "created_at",
        },
    },
    "unknown_partial_signature.sql": {
        "version": 2,
        "tables": {"tracks", "playlists"},
        "track_columns": {"id", "path", "title"},
    },
}


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def validate_fixture(name: str, expected: dict[str, object]) -> None:
    sql = (FIXTURE_DIR / name).read_text(encoding="utf-8")
    connection = sqlite3.connect(":memory:")
    try:
        connection.executescript(sql)
        version = connection.execute("PRAGMA user_version").fetchone()[0]
        tables = {
            row[0]
            for row in connection.execute(
                "SELECT name FROM sqlite_master WHERE type = 'table'"
            )
        }
        track_columns = {
            row[1] for row in connection.execute('PRAGMA table_info("tracks")')
        }
        assert version == expected["version"], (name, version)
        assert expected["tables"].issubset(tables), (name, tables)
        assert expected["track_columns"].issubset(track_columns), (
            name,
            track_columns,
        )
    finally:
        connection.close()


def validate_read_only_open() -> None:
    sql = (FIXTURE_DIR / "canonical_v2_signature.sql").read_text(
        encoding="utf-8"
    )
    with tempfile.TemporaryDirectory(prefix="mudoo-sqlite-preflight-") as temp:
        database_path = Path(temp) / "readonly-check.db"
        writable = sqlite3.connect(database_path)
        try:
            writable.executescript(sql)
            writable.commit()
        finally:
            writable.close()

        before = digest(database_path)
        readonly = sqlite3.connect(
            f"file:{database_path.as_posix()}?mode=ro", uri=True
        )
        try:
            assert readonly.execute("PRAGMA user_version").fetchone()[0] == 2
            try:
                readonly.execute("CREATE TABLE must_not_exist (id INTEGER)")
            except sqlite3.OperationalError:
                pass
            else:
                raise AssertionError("Read-only SQLite connection accepted DDL")
        finally:
            readonly.close()

        after = digest(database_path)
        assert before == after, "Read-only inspection changed the database file"


def main() -> None:
    for fixture, expected in EXPECTED.items():
        validate_fixture(fixture, expected)
        print(f"PASS: {fixture}")
    validate_read_only_open()
    print("PASS: SQLite read-only open rejects writes without file changes")


if __name__ == "__main__":
    main()
