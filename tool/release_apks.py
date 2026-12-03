#!/usr/bin/env python3
"""Check APK identity, native ABI sets, signatures and generate updater manifest."""
import hashlib
import json
import re
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ABIS = ('armeabi-v7a', 'arm64-v8a', 'x86_64')
PACKAGE = 'alsistemas.taticamanager'

def main():
    aapt, apksigner = sys.argv[1:3]
    version = (ROOT / 'VERSION').read_text().strip()
    code = int(re.search(r'^version: .*\+(\d+)$', (ROOT/'pubspec.yaml').read_text(), re.M).group(1))
    assets, certs = [], set()
    for abi in (*ABIS, 'universal'):
        path = ROOT / 'dist' / f'TaticaManager-{abi}.apk'
        badging = subprocess.check_output([aapt, 'dump', 'badging', str(path)], text=True)
        assert f"name='{PACKAGE}'" in badging.splitlines()[0], badging.splitlines()[0]
        assert f"versionName='{version}'" in badging.splitlines()[0], badging.splitlines()[0]
        assert f"versionCode='{code}'" in badging.splitlines()[0], badging.splitlines()[0]
        assert "targetSdkVersion:'36'" in badging, 'targetSdk inválido'
        with zipfile.ZipFile(path) as apk:
            flutter_abis = {name.split('/')[1] for name in apk.namelist() if re.fullmatch(r'lib/[^/]+/libflutter\.so', name)}
            expected = set(ABIS) if abi == 'universal' else {abi}
            native_abis = {name.split('/')[1] for name in apk.namelist() if re.fullmatch(r'lib/[^/]+/[^/]+\.so', name)}
            assert native_abis == expected, (path.name, native_abis, expected)
            assert flutter_abis == expected, (path.name, flutter_abis, expected)
            for target in expected:
                assert f'lib/{target}/libapp.so' in apk.namelist(), (path.name, target)
        signature = subprocess.check_output([apksigner, 'verify', '--print-certs', str(path)], text=True)
        digest = re.search(r'Signer #1 certificate SHA-256 digest: ([a-fA-F0-9]+)', signature)
        assert digest, signature
        certs.add(digest.group(1))
        with path.open('rb') as handle:
            sha = hashlib.file_digest(handle, 'sha256').hexdigest()
        assets.append({'abi': abi, 'name': path.name, 'bytes': path.stat().st_size, 'sha256': sha})
    assert len(certs) == 1, 'APKs assinados com certificados diferentes'
    notes = (ROOT / 'docs' / f'RELEASE_{version}.md').read_text().strip()
    manifest = {'schema': 1, 'packageId': PACKAGE, 'version': version, 'versionCode': code, 'notes': notes, 'assets': assets}
    (ROOT/'dist'/'update.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2)+'\n')
    print(f'4 APKs validados: {PACKAGE} {version} ({code})')

if __name__ == '__main__':
    main()
