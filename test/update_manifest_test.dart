import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/features/updates/update_manifest.dart';

Map<String, dynamic> manifest() => {
  'schema': 1,
  'packageId': 'alsistemas.taticamanager',
  'version': '0.1.1.150',
  'versionCode': 151,
  'notes': 'Teste',
  'assets': [for (final abi in UpdateManifest.architectures) {
    'abi': abi, 'name': 'TaticaManager-$abi.apk', 'bytes': 100,
    'sha256': List.filled(64, 'a').join(),
  }],
};

void main() {
  test('seleciona ABI preferida e universal como fallback', () {
    final parsed = UpdateManifest.fromJson(manifest());
    expect(parsed.select(['arm64-v8a', 'armeabi-v7a']).abi, 'arm64-v8a');
    expect(parsed.select(['armeabi-v7a']).abi, 'armeabi-v7a');
    expect(parsed.select(['x86_64']).abi, 'x86_64');
    expect(parsed.select(['x86']).abi, 'universal');
  });
  test('rejeita identificador de outro aplicativo', () {
    final data = manifest()..['packageId'] = 'outro.app';
    expect(() => UpdateManifest.fromJson(data), throwsFormatException);
  });
  test('rejeita nome de arquivo inesperado e hashes inválidos', () {
    final data = manifest();
    (data['assets'] as List).first['name'] = '../malicioso.apk';
    expect(() => UpdateManifest.fromJson(data), throwsFormatException);
    final other = manifest();
    (other['assets'] as List).first['sha256'] = 'invalid';
    expect(() => UpdateManifest.fromJson(other), throwsFormatException);
  });
}
