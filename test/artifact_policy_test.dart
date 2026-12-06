import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('APK experimental exige opt-in e não publica release oficial', () {
    final workflow = File('.github/workflows/flutter-ci.yml').readAsStringSync();
    expect(workflow, contains('national_cup_test:'));
    expect(workflow, contains('default: false'));
    expect(workflow, contains('TATICA_NATIONAL_CUP_TEST='));
    expect(workflow, contains('-copa-teste'));
    expect(RegExp('if: inputs.national_cup_test != true').allMatches(workflow), hasLength(2));
    final config = File('lib/domain/career/new_career_config.dart').readAsStringSync();
    expect(config, contains('defaultValue: false'));
    expect(config, contains('this.experimentalNationalCup = false'));
  });
  test('GitHub Actions distribui APKs e metadados apenas no release oficial', () {
    final workflow = File('.github/workflows/flutter-ci.yml').readAsStringSync();
    for (final abi in ['armeabi-v7a', 'arm64-v8a', 'x86_64', 'universal']) {
      expect(workflow, contains('Upload APK $abi'));
      expect(workflow, contains('path: dist/TaticaManager-$abi.apk'));
    }
    expect(workflow, contains('merge-multiple: true'));
    expect(workflow, isNot(contains('path: dist/*.apk')));
    expect(workflow, contains('dist/update.json'));
    expect(workflow, contains('gh release create'));
    expect(workflow, contains("needs.android.outputs.persistent == 'true'"));
    expect(workflow, isNot(contains('Upload lockfile')));
  });
}
