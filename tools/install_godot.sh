#!/usr/bin/env bash
# 클라우드 작업 환경에 Godot 4.7.2 를 설치한다 (디렉터 컴퓨터와 같은 버전).
# 작업 환경은 초기화될 수 있으므로, godot 명령이 없으면 이 스크립트를 다시 실행한다.
set -euo pipefail
V=4.7.2
mkdir -p /opt/godot && cd /opt/godot
curl -sSL -o godot.zip "https://godot-releases.nbg1.your-objectstorage.com/${V}-stable/Godot_v${V}-stable_linux.x86_64.zip"
unzip -o -q godot.zip
chmod +x "Godot_v${V}-stable_linux.x86_64"
ln -sf "/opt/godot/Godot_v${V}-stable_linux.x86_64" /usr/local/bin/godot
godot --version
# 화면 확인: xvfb-run -a -s "-screen 0 1920x1080x24" godot --path <프로젝트> --rendering-driver opengl3
