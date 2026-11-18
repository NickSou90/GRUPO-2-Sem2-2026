#!/usr/bin/env bash
# Compila el front web para el Static Site de Render (ver docs/despliegue-render.md).
# Render no trae Flutter: se descarga la versión fijada en FLUTTER_VERSION.
# Se ejecuta desde Frontend/medisync (Root Directory del servicio).
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.47.9}"
: "${API_BASE_URL:?Falta la variable de entorno API_BASE_URL (URL del backend)}"

FLUTTER_DIR="${HOME}/flutter-${FLUTTER_VERSION}"
if [ ! -x "${FLUTTER_DIR}/bin/flutter" ]; then
  git clone --depth 1 --branch "${FLUTTER_VERSION}" https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
fi
export PATH="${FLUTTER_DIR}/bin:${PATH}"

flutter config --no-analytics > /dev/null
flutter --version
flutter pub get
flutter build web --release --dart-define=API_BASE_URL="${API_BASE_URL}"
