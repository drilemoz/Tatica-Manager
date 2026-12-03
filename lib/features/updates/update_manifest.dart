class UpdateAsset {
  const UpdateAsset(this.abi, this.name, this.bytes, this.sha256);

  final String abi;
  final String name;
  final int bytes;
  final String sha256;
}

class UpdateManifest {
  const UpdateManifest(this.version, this.versionCode, this.notes, this.assets);

  final String version;
  final int versionCode;
  final String notes;
  final List<UpdateAsset> assets;
  static const packageId = 'alsistemas.taticamanager';
  static const architectures = ['armeabi-v7a', 'arm64-v8a', 'x86_64', 'universal'];

  factory UpdateManifest.fromJson(Map<String, dynamic> json) {
    final version = json['version'];
    final code = json['versionCode'];
    if (json['schema'] != 1 || json['packageId'] != packageId ||
        version is! String || !RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(version) ||
        code is! int || code <= 0 || code > 2100000000) {
      throw const FormatException('Metadados de atualização incompatíveis.');
    }
    final raw = json['assets'];
    if (raw is! List || raw.length != architectures.length) {
      throw const FormatException('Lista de APKs inválida.');
    }
    final assets = <UpdateAsset>[];
    for (final entry in raw) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('APK inválido.');
      }
      final abi = entry['abi'];
      final name = entry['name'];
      final size = entry['bytes'];
      final digest = entry['sha256'];
      if (abi is! String || !architectures.contains(abi) ||
          assets.any((asset) => asset.abi == abi) ||
          name != 'TaticaManager-$abi.apk' || size is! int || size <= 0 ||
          size > 1024 * 1024 * 1024 || digest is! String ||
          !RegExp(r'^[a-f0-9]{64}$').hasMatch(digest)) {
        throw const FormatException('Dados do APK inválidos.');
      }
      assets.add(UpdateAsset(abi, name as String, size, digest));
    }
    return UpdateManifest(version, code, (json['notes'] as String?) ?? '', assets);
  }

  UpdateAsset select(List<String> abis) {
    for (final abi in abis) {
      for (final asset in assets) {
        if (asset.abi == abi) return asset;
      }
    }
    return assets.firstWhere((asset) => asset.abi == 'universal');
  }
}
