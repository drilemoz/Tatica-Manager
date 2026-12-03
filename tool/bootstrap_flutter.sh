#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
command -v flutter >/dev/null || { echo "Flutter não instalado" >&2; exit 1; }
test -f android/app/src/main/kotlin/alsistemas/taticamanager/MainActivity.kt || { echo "Restaure a plataforma Android versionada; não recrie pelo template." >&2; exit 1; }
python3 tool/configure_platforms.py
flutter pub get
