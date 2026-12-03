import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('GitHub Actions distribui APKs e metadados apenas no release oficial', () {
    final workflow = File('.github/workflows/flutter-ci.yml').readAsStringSync();
    expect(workflow, contains('Upload dos quatro APKs'));
    expect(workflow, contains('path: dist/*.apk'));
    expect(workflow, contains('dist/update.json'));
    expect(workflow, contains('gh release create'));
    expect(workflow, contains("needs.android.outputs.persistent == 'true'"));
    expect(workflow, isNot(contains('Upload lockfile')));
  });
}
