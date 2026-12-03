#!/usr/bin/env bash
# GitHub-hosted Android SDK: use installed command-line tools, not legacy `tools`.
set -euo pipefail

sdk_root=''
for candidate in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" /usr/local/lib/android/sdk; do
  if [[ -n "$candidate" && -d "$candidate" ]]; then
    sdk_root="$candidate"
    break
  fi
done
if [[ -z "$sdk_root" ]]; then
  echo '::error::Android SDK não encontrado no runner.' >&2
  exit 1
fi
export ANDROID_HOME="$sdk_root" ANDROID_SDK_ROOT="$sdk_root"
if [[ -n "${GITHUB_ENV:-}" ]]; then
  printf 'ANDROID_HOME=%s\nANDROID_SDK_ROOT=%s\n' "$sdk_root" "$sdk_root" >> "$GITHUB_ENV"
fi

platform="$sdk_root/platforms/android-36/android.jar"
build_tools="$sdk_root/build-tools/36.0.0"
ready() {
  [[ -f "$platform" && -x "$build_tools/aapt" && -x "$build_tools/apksigner" && -x "$build_tools/aapt2" ]]
}

if ready; then
  echo 'Android 36 e Build Tools 36.0.0 já disponíveis.'
else
  manager="$sdk_root/cmdline-tools/latest/bin/sdkmanager"
  if [[ ! -x "$manager" ]]; then
    manager=''
    # Versioned command-line tools are present even when sdkmanager is not on PATH.
    while IFS= read -r candidate; do
      if [[ -x "$candidate" ]]; then
        manager="$candidate"
        break
      fi
    done < <(find "$sdk_root/cmdline-tools" -maxdepth 3 -type f -name sdkmanager 2>/dev/null | sort -Vr)
  fi
  if [[ -z "$manager" || ! -x "$manager" ]]; then
    echo '::error::sdkmanager não encontrado em cmdline-tools do Android SDK.' >&2
    exit 1
  fi
  echo "SDK manager: $manager"
  # Ignore SIGPIPE from yes when sdkmanager closes stdin, not sdkmanager failures.
  (set +o pipefail; yes | "$manager" --sdk_root="$sdk_root" --licenses)
  "$manager" --sdk_root="$sdk_root" --install 'platforms;android-36' 'build-tools;36.0.0'
fi

if ! ready; then
  echo '::error::Android 36 ou Build Tools 36.0.0 incompletos após configuração.' >&2
  exit 1
fi
echo "SDK validado: $sdk_root"
