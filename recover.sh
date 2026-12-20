#!/usr/bin/env bash
# Mathani Al-Quran — one-command APK recovery pipeline.
#
#   ./recover.sh [APK] [WORKDIR] [STAGES]
#
#   APK      default: mathani-alquran-1.1.14.apk (downloaded from the GitHub release if missing)
#   WORKDIR  default: build
#   STAGES   default: decode,build,sign,jadx   (any comma-separated subset, in that order)
#
# Requires bash, curl, unzip and java 11+. apktool, jadx and uber-apk-signer are
# downloaded into $WORKDIR/tools on first run, so nothing else needs installing.
#
# Stages:
#   decode  apktool d  -> $WORKDIR/apktool_out      smali + res + assets + AndroidManifest.xml
#   build   apktool b  -> $WORKDIR/rebuilt.apk      reassembles the decoded tree
#   sign    uber-apk-signer -> $WORKDIR/signed/     zipalign + v1/v2/v3 signature
#   jadx    jadx on classes4.dex -> $WORKDIR/jadx_app   Java reference sources
#
# Rebuild after editing smali/resources:  ./recover.sh app.apk build build,sign
set -euo pipefail

APK="${1:-mathani-alquran-1.1.14.apk}"
WORK="${2:-build}"
STAGES="${3:-decode,build,sign,jadx}"
APK_URL="https://github.com/saidmo1/mathani-alquran/releases/download/v1.1.14/mathani-alquran-1.1.14.apk"

APKTOOL_VER=2.10.0
JADX_VER=1.5.1
UAS_VER=1.3.0

die() { echo "error: $*" >&2; exit 1; }
want() { case ",$STAGES," in *",$1,"*) return 0;; *) return 1;; esac; }

command -v java >/dev/null || die "java 11+ is required"
command -v curl >/dev/null || die "curl is required"
command -v unzip >/dev/null || die "unzip is required"

mkdir -p "$WORK/tools"
TOOLS="$WORK/tools"

if [ ! -f "$APK" ]; then
  echo "==> APK not found locally, downloading $APK_URL"
  curl -fL --retry 3 -o "$APK" "$APK_URL" || die "could not download the APK"
fi
echo "==> APK: $APK"
command -v sha256sum >/dev/null && sha256sum "$APK"
echo "==> stages: $STAGES"

# ---------------------------------------------------------------- toolchain
[ -f "$TOOLS/apktool.jar" ] || {
  echo "==> downloading apktool $APKTOOL_VER"
  curl -fL --retry 3 -o "$TOOLS/apktool.jar" \
    "https://github.com/iBotPeaches/Apktool/releases/download/v${APKTOOL_VER}/apktool_${APKTOOL_VER}.jar"
}

if want jadx && [ ! -x "$TOOLS/jadx/bin/jadx" ]; then
  echo "==> downloading jadx $JADX_VER"
  curl -fL --retry 3 -o "$TOOLS/jadx.zip" \
    "https://github.com/skylot/jadx/releases/download/v${JADX_VER}/jadx-${JADX_VER}.zip"
  unzip -q -o "$TOOLS/jadx.zip" -d "$TOOLS/jadx"
  chmod +x "$TOOLS/jadx/bin/jadx"
fi

if want sign && [ ! -f "$TOOLS/uber-apk-signer.jar" ]; then
  echo "==> downloading uber-apk-signer $UAS_VER"
  curl -fL --retry 3 -o "$TOOLS/uber-apk-signer.jar" \
    "https://github.com/patrickfav/uber-apk-signer/releases/download/v${UAS_VER}/uber-apk-signer-${UAS_VER}.jar"
fi

# ---------------------------------------------------------------- 1. decode
if want decode; then
  echo "==> [decode] apktool d -> $WORK/apktool_out"
  java -jar "$TOOLS/apktool.jar" d "$APK" -o "$WORK/apktool_out" -f
fi

# ---------------------------------------------------------------- 2. build
if want build; then
  echo "==> [build] apktool b -> $WORK/rebuilt.apk"
  java -jar "$TOOLS/apktool.jar" b "$WORK/apktool_out" -o "$WORK/rebuilt.apk"
fi

# ---------------------------------------------------------------- 3. sign
if want sign; then
  echo "==> [sign] uber-apk-signer -> $WORK/signed/"
  # A debug keystore is generated when none is supplied. To produce a build that can
  # install over an existing install, sign with the app's own key instead:
  #   java -jar $TOOLS/uber-apk-signer.jar -a rebuilt.apk --ks my.keystore --ksAlias alias ...
  java -jar "$TOOLS/uber-apk-signer.jar" -a "$WORK/rebuilt.apk" --allowResign -o "$WORK/signed"
fi

# ---------------------------------------------------------------- 4. reference sources
if want jadx; then
  echo "==> [jadx] reference sources -> $WORK/jadx_app"
  mkdir -p "$WORK/dex"
  unzip -o -q "$APK" classes4.dex -d "$WORK/dex"
  "$TOOLS/jadx/bin/jadx" --no-res -d "$WORK/jadx_app" "$WORK/dex/classes4.dex" || \
    echo "    (jadx reported a few classes it could not decompile; that is expected)"
fi

echo "==> done"
