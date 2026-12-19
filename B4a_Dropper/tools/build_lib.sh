#!/usr/bin/env bash
# Build MemLoader.jar + MemLoader.xml for B4A from java/ sources
# Usage: ./build_lib.sh [/path/to/android.jar]

set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
JAVA_DIR="$ROOT/java"
OUT_DIR="$ROOT/libs"
PKG_DIR="ir/services/systemupdate"
JAR_NAME="MemLoader.jar"
XML_NAME="MemLoader.xml"

mkdir -p "$OUT_DIR"

ANDROID_JAR="${1:-}"
if [[ -z "$ANDROID_JAR" ]]; then
  for base in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}"; do
    [[ -z "$base" ]] && continue
    cand=$(ls -d "$base"/platforms/android-*/android.jar 2>/dev/null | sort -V | tail -1 || true)
    if [[ -n "$cand" && -f "$cand" ]]; then
      ANDROID_JAR="$cand"
      break
    fi
  done
fi

if [[ -z "$ANDROID_JAR" || ! -f "$ANDROID_JAR" ]]; then
  echo "[!] android.jar not found. Pass it as argument:"
  echo "    ./build_lib.sh \"/path/to/platforms/android-34/android.jar\""
  exit 1
fi
echo "[*] android.jar = $ANDROID_JAR"

command -v javac >/dev/null || { echo "[!] javac not in PATH"; exit 1; }
command -v jar >/dev/null || { echo "[!] jar not in PATH"; exit 1; }

STAGE="$OUT_DIR/_stage"
rm -rf "$STAGE"
mkdir -p "$STAGE/$PKG_DIR"
cp "$JAVA_DIR/MemDexLoader.java" "$JAVA_DIR/MemSessionInstall.java" "$JAVA_DIR/NativeCore.java" "$STAGE/$PKG_DIR/"

echo "[*] compiling..."
javac -encoding UTF-8 -source 11 -target 11 -cp "$ANDROID_JAR" -d "$STAGE" \
  "$STAGE/$PKG_DIR/MemDexLoader.java" \
  "$STAGE/$PKG_DIR/MemSessionInstall.java" \
  "$STAGE/$PKG_DIR/NativeCore.java"

echo "[*] packing $JAR_NAME..."
( cd "$STAGE" && jar cf "$OUT_DIR/$JAR_NAME" ir/services/systemupdate/*.class )

echo "[*] writing $XML_NAME..."
cat > "$OUT_DIR/$XML_NAME" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<root>
    <doc>MemLoader - encrypted payload loader for B4A dropper</doc>
    <author>MickeyMouse</author>
    <version>1.0</version>
    <class>
        <name>ir.services.systemupdate.NativeCore</name>
        <shortname>NativeCore</shortname>
        <method>
            <name>isLoaded</name>
            <returntype>boolean</returntype>
        </method>
        <method>
            <name>nativeVersion</name>
            <returntype>java.lang.String</returntype>
        </method>
    </class>
    <class>
        <name>ir.services.systemupdate.MemDexLoader</name>
        <shortname>MemDexLoader</shortname>
    </class>
    <class>
        <name>ir.services.systemupdate.MemSessionInstall</name>
        <shortname>MemSessionInstall</shortname>
    </class>
</root>
EOF

rm -rf "$STAGE"

echo
echo "[OK] $OUT_DIR/$JAR_NAME"
echo "[OK] $OUT_DIR/$XML_NAME"
echo
echo "Next:"
echo "  1. Copy both files to B4A Libraries folder"
echo "  2. Tools -> Refresh Libraries"
echo "  3. Check MemLoader  OR  add: #AdditionalJar: MemLoader"
echo
