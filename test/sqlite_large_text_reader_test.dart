import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:tatica_manager/core/database/sqlite_large_text_reader.dart';

void main() {
  test('reconstitui texto maior que 2 MiB sem cortar caracteres UTF-8', () async {
    final prefix = 'x' * (SqliteLargeTextReader.chunkBytes - 1);
    final value = '$prefix😀${'São João ç ' * 250000}';
    final db = _BoundedExecutor(value);
    final actual = await SqliteLargeTextReader.read(
      db, SqliteLargeTextField.appValue, 'default_club_identity_pack',
    );
    expect(actual, value);
    expect(db.chunkCount, greaterThan(16));
    expect(db.maxChunk, SqliteLargeTextReader.chunkBytes);
  });

  test('lê saves grandes e aceita limites exatos de bloco', () async {
    final value = 'x' * (SqliteLargeTextReader.chunkBytes * 2);
    final db = _BoundedExecutor(value);
    expect(await SqliteLargeTextReader.read(
      db, SqliteLargeTextField.careerPayload, 'career-1',
    ), value);
    expect(db.chunkCount, 2);
    expect(db.lastSql, contains('FROM career_saves WHERE id = ?'));
  });

  test('distingue registro ausente, NULL e texto vazio', () async {
    for (final db in [_BoundedExecutor(null, missing: true), _BoundedExecutor(null)]) {
      expect(await SqliteLargeTextReader.read(
        db, SqliteLargeTextField.appValue, 'key',
      ), isNull);
      expect(db.chunkCount, 0);
    }
    final empty = _BoundedExecutor('');
    expect(await SqliteLargeTextReader.read(
      empty, SqliteLargeTextField.appValue, 'key',
    ), '');
    expect(empty.chunkCount, 0);
  });

  test('rejeita leitura truncada em vez de devolver JSON incompleto', () async {
    final db = _BoundedExecutor('texto', truncate: true);
    await expectLater(SqliteLargeTextReader.read(
      db, SqliteLargeTextField.legacyCareerPayload, 1,
    ), throwsStateError);
  });
}

/// Models the SQLite result contract and rejects unbounded projections.
/// Real SQL is independently exercised by tool/verify_sqlite_large_text.py.
class _BoundedExecutor implements DatabaseExecutor {
  _BoundedExecutor(String? value, {this.missing = false, this.truncate = false})
      : data = value == null ? null : Uint8List.fromList(utf8.encode(value));

  final Uint8List? data;
  final bool missing;
  final bool truncate;
  int chunkCount = 0;
  int maxChunk = 0;
  String lastSql = '';

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [List<Object?>? arguments]
  ) async {
    lastSql = sql;
    if (sql.startsWith('SELECT length(CAST(')) {
      expect(arguments, hasLength(1));
      return missing ? [] : [{'byte_count': data?.length}];
    }
    expect(sql, startsWith('SELECT substr(CAST('));
    final args = arguments!;
    expect(args, hasLength(3));
    final offset = (args[0] as int) - 1;
    final count = args[1] as int;
    expect(count, inInclusiveRange(1, SqliteLargeTextReader.chunkBytes));
    expect(offset, chunkCount * SqliteLargeTextReader.chunkBytes);
    chunkCount++;
    if (count > maxChunk) {
      maxChunk = count;
    }
    return [{'chunk': data!.sublist(offset, offset + count - (truncate ? 1 : 0))}];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
