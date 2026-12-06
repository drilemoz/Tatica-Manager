import 'dart:convert';
import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

/// Only known table/column combinations can be interpolated into SQL.
enum SqliteLargeTextField {
  appValue('app_meta', 'value', 'key'),
  careerPayload('career_saves', 'payload', 'id'),
  legacyCareerPayload('career_saves_legacy', 'payload', 'id');

  const SqliteLargeTextField(this.table, this.column, this.key);

  final String table;
  final String column;
  final String key;
}

/// Reads existing UTF-8 SQLite TEXT without putting a full large value into
/// Android's CursorWindow. Call within a transaction (including onUpgrade)
/// so the length and chunks always describe the same version of the row.
abstract final class SqliteLargeTextReader {
  static const int chunkBytes = 128 * 1024;

  static Future<String?> read(
    DatabaseExecutor db,
    SqliteLargeTextField field,
    Object id,
  ) async {
    final blob = 'CAST(${field.column} AS BLOB)';
    final source = 'FROM ${field.table} WHERE ${field.key} = ? LIMIT 1';
    final lengths = await db.rawQuery(
      'SELECT length($blob) AS byte_count $source',
      [id],
    );
    if (lengths.isEmpty) return null;
    final length = lengths.single['byte_count'] as int?;
    if (length == null) return null;
    if (length == 0) return '';

    final bytes = BytesBuilder(copy: false);
    for (var offset = 0; offset < length; offset += chunkBytes) {
      final remaining = length - offset;
      final count = remaining < chunkBytes ? remaining : chunkBytes;
      final rows = await db.rawQuery(
        'SELECT substr($blob, ?, ?) AS chunk $source',
        [offset + 1, count, id],
      );
      final chunk = rows.isEmpty ? null : rows.single['chunk'];
      if (chunk is! Uint8List || chunk.length != count) {
        throw StateError('Leitura SQLite incompleta: ${field.table}.');
      }
      bytes.add(chunk);
    }
    // Decode only after joining the bytes: a chunk boundary may split a
    // multibyte character (accent, emoji, etc.). Never decode partial JSON.
    return utf8.decode(bytes.takeBytes());
  }
}
