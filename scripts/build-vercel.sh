#!/usr/bin/env bash
set -euo pipefail

FLUTTER_DIR="/tmp/flutter"

if ! command -v flutter >/dev/null 2>&1; then
  if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
    git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$FLUTTER_DIR"
  fi
  export PATH="$FLUTTER_DIR/bin:$PATH"
fi

flutter config --enable-web
flutter pub get

BUILD_ARGS=(--release)

if [ -n "${SUPABASE_URL:-}" ]; then
  BUILD_ARGS+=("--dart-define=SUPABASE_URL=$SUPABASE_URL")
fi

if [ -n "${SUPABASE_PUBLISHABLE_KEY:-}" ]; then
  BUILD_ARGS+=("--dart-define=SUPABASE_PUBLISHABLE_KEY=$SUPABASE_PUBLISHABLE_KEY")
fi

flutter build web "${BUILD_ARGS[@]}"
