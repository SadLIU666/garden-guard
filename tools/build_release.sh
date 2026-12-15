#!/bin/bash
# 导出全部平台并打包：Linux / Windows(安装包+免安装) / Web / Android
# 用法：tools/build_release.sh   （密钥从 /workspace/garden-guard-keys 读取，不在仓库里）
set -e
cd "$(dirname "$0")/.."
unset XDG_DATA_HOME
VER=1.2.1
REL=/workspace/gg-release
OUT=$REL/out
ASSETS=$REL/assets
KEYS=/workspace/garden-guard-keys
rm -rf "$OUT" "$ASSETS"; mkdir -p "$OUT"/{linux,windows,web,android} "$ASSETS"

echo "== Linux"
godot --headless --export-release "Linux" "$OUT/linux/GardenGuard.x86_64" 2>&1 | grep -iE "error|warn" | grep -v "^$" || true
echo "== Windows"
godot --headless --export-release "Windows" "$OUT/windows/GardenGuard.exe" 2>&1 | grep -iE "error|warn" || true
echo "== Web"
godot --headless --export-release "Web" "$OUT/web/index.html" 2>&1 | grep -iE "error|warn" || true
echo "== Android"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYS/release.keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$(grep '^alias=' $KEYS/release.keystore.txt | cut -d= -f2-)"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(grep '^password=' $KEYS/release.keystore.txt | cut -d= -f2-)"
godot --headless --export-release "Android" "$OUT/android/GardenGuard.apk" 2>&1 | grep -iE "error|warn" || true
godot --headless --export-release "Android32" "$OUT/android/GardenGuard-armv7.apk" 2>&1 | grep -iE "error|warn" || true
unset GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD

cp LICENSE "$OUT/windows/LICENSE.txt"; cp LICENSE "$OUT/linux/LICENSE.txt"
cat > "$OUT/linux/README.txt" <<'EOF'
花园守卫战 v1.2.1 (Linux x86_64)
运行：chmod +x GardenGuard.x86_64 && ./GardenGuard.x86_64
EOF
cat > "$OUT/windows/README.txt" <<'EOF'
花园守卫战 v1.2.1 免安装版
双击 GardenGuard.exe 即可开始游戏。存档位于 %APPDATA%\Godot\app_userdata\花园守卫战
EOF
chmod +x "$OUT/linux/GardenGuard.x86_64"

echo "== 打包"
python3 - "$OUT" "$ASSETS" "$VER" <<'PY'
import sys, os, zipfile
out, assets, ver = sys.argv[1:4]
def z(src, name, prefix):
    with zipfile.ZipFile(os.path.join(assets, name), 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for root, _, files in os.walk(src):
            for f in files:
                p = os.path.join(root, f)
                arc = os.path.join(prefix, os.path.relpath(p, src)) if prefix else os.path.relpath(p, src)
                zi = zipfile.ZipInfo.from_file(p, arc)
                zi.compress_type = zipfile.ZIP_DEFLATED
                with open(p, 'rb') as fh:
                    zf.writestr(zi, fh.read(), compresslevel=9)
z(os.path.join(out, 'linux'), f'GardenGuard-{ver}-Linux-x86_64.zip', 'GardenGuard')
z(os.path.join(out, 'windows'), f'GardenGuard-{ver}-Windows-Portable.zip', 'GardenGuard')
z(os.path.join(out, 'web'), f'GardenGuard-{ver}-Web.zip', '')
PY
cp "$OUT/android/GardenGuard.apk" "$ASSETS/GardenGuard-$VER-Android.apk"
cp "$OUT/android/GardenGuard-armv7.apk" "$ASSETS/GardenGuard-$VER-Android-armv7-32bit.apk"
makensis -V2 -DSRC="$OUT/windows" -DOUT="$ASSETS/GardenGuard-$VER-Windows-Setup.exe" -DICON="$PWD/icon.ico" tools/installer.nsi
ls -la "$ASSETS"
