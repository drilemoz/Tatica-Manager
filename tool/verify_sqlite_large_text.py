#!/usr/bin/env python3
"""Regression: execute the Dart reader's SQL templates against real SQLite.
Does not emulate Android CursorWindow or run Dart. No external dependencies.
"""
import json
import re
import sqlite3
from pathlib import Path

root = Path(__file__).resolve().parents[1]
source = (root / 'lib/core/database/sqlite_large_text_reader.dart').read_text()
chunk = int(re.search(r'chunkBytes = (\d+) \* 1024', source)[1]) * 1024
length_query = re.search(r"'(SELECT length\(\$blob\).*?\$source)'", source)[1]
chunk_query = re.search(r"'(SELECT substr\(\$blob.*?\$source)'", source)[1]

with sqlite3.connect(':memory:') as db:
    assert db.execute('PRAGMA encoding').fetchone()[0] == 'UTF-8'
    db.executescript('''
        CREATE TABLE app_meta(key TEXT PRIMARY KEY, value TEXT);
        CREATE TABLE career_saves(id TEXT PRIMARY KEY, payload TEXT);
        CREATE TABLE career_saves_legacy(id INTEGER PRIMARY KEY, payload TEXT);
    ''')
    def read(table, column, key, id):
        substitutions = {'$blob': f'CAST({column} AS BLOB)',
                         '$source': f'FROM {table} WHERE {key} = ? LIMIT 1'}
        def sql(template):
            for old, new in substitutions.items():
                template = template.replace(old, new)
            return template
        row = db.execute(sql(length_query), (id,)).fetchone()
        if row is None or row[0] is None:
            return None
        total = row[0]
        parts = []
        for offset in range(0, total, chunk):
            size = min(chunk, total - offset)
            part, = db.execute(sql(chunk_query), (offset + 1, size, id)).fetchone()
            assert isinstance(part, bytes) and len(part) == size <= chunk
            parts.append(part)
        return b''.join(parts).decode('utf-8')

    # A multibyte emoji straddles a chunk boundary; representative oversized
    # JSON for each existing table, including base64-like data and accents.
    payload = json.dumps({'name': 'x' * (chunk - len('{"name": "') - 1) + '😀',
                          'clubs': ['São João ç ' + 'A' * 200000] * 25}, ensure_ascii=False)
    assert len(payload.encode()) > 2 * 1024 * 1024
    for table, column, key, id in [('app_meta', 'value', 'key', 'default_club_identity_pack'),
                                   ('career_saves', 'payload', 'id', 'career-1'),
                                   ('career_saves_legacy', 'payload', 'id', 1)]:
        db.execute(f'INSERT INTO {table} VALUES (?, ?)', (id, payload))
        assert read(table, column, key, id) == payload
        assert json.loads(read(table, column, key, id)) == json.loads(payload)
        assert db.execute(f'SELECT {column} FROM {table} WHERE {key}=?', (id,)).fetchone()[0] == payload
        print(f'{table}: {len(payload.encode()):,} bytes restored unchanged; max chunk {chunk:,}')
    for key, value in [('empty', ''), ('null', None), ('exact', 'a' * chunk), ('nul', 'a\0b'), ('small', 'São João')]:
        db.execute('INSERT INTO app_meta VALUES (?, ?)', (key, value))
        assert read('app_meta', 'value', 'key', key) == value
    assert read('app_meta', 'value', 'key', 'missing') is None
    print('Empty, NULL, missing, exact boundary, NUL and small UTF-8: OK')
