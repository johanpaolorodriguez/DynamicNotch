#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PROJECT_PATH="${PROJECT_PATH:-$ROOT_DIR/DynamicNotch.xcodeproj}"
SCHEME="${SCHEME:-DynamicNotch}"
CONFIGURATION="${CONFIGURATION:-Release}"
DESTINATION="${DESTINATION:-platform=macOS}"
DERIVED_DATA_PATH="${DERIVED_DATA_PATH:-/private/tmp/DynamicNotchDerivedData}"
CLONED_SOURCE_PACKAGES_PATH="${CLONED_SOURCE_PACKAGES_PATH:-}"
INSTALL_DIR="${INSTALL_DIR:-/Applications}"
APP_NAME="${APP_NAME:-DynamicNotch.app}"
# Signing identity for the installed app. A stable identity keeps macOS privacy approvals
# (Accessibility, audio capture) across rebuilds; ad-hoc builds lose them every time.
# Defaults to the first valid "Apple Development" certificate in the keychain; set to "-" for ad-hoc.
SIGN_IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null | awk '/"Apple Development:/ {print $2; exit}')}"

APP_PATH="$DERIVED_DATA_PATH/Build/Products/$CONFIGURATION/$APP_NAME"
TARGET_PATH="$INSTALL_DIR/$APP_NAME"

echo "Building $APP_NAME ($CONFIGURATION)..."
if [[ -n "$CLONED_SOURCE_PACKAGES_PATH" ]]; then
  xcodebuild \
    -resolvePackageDependencies \
    -project "$PROJECT_PATH" \
    -scheme "$SCHEME" \
    -clonedSourcePackagesDirPath "$CLONED_SOURCE_PACKAGES_PATH"
else
  xcodebuild \
    -resolvePackageDependencies \
    -project "$PROJECT_PATH" \
    -scheme "$SCHEME"
fi

if [[ -n "$CLONED_SOURCE_PACKAGES_PATH" ]]; then
  xcodebuild \
    -project "$PROJECT_PATH" \
    -scheme "$SCHEME" \
    -configuration "$CONFIGURATION" \
    -destination "$DESTINATION" \
    -derivedDataPath "$DERIVED_DATA_PATH" \
    -clonedSourcePackagesDirPath "$CLONED_SOURCE_PACKAGES_PATH" \
    CODE_SIGNING_ALLOWED=NO \
    build
else
  xcodebuild \
    -project "$PROJECT_PATH" \
    -scheme "$SCHEME" \
    -configuration "$CONFIGURATION" \
    -destination "$DESTINATION" \
    -derivedDataPath "$DERIVED_DATA_PATH" \
    CODE_SIGNING_ALLOWED=NO \
    build
fi

if [[ ! -d "$APP_PATH" ]]; then
  echo "Build finished, but app was not found at: $APP_PATH" >&2
  exit 1
fi

if [[ -n "$SIGN_IDENTITY" ]]; then
  echo "Signing with $SIGN_IDENTITY..."
  codesign --force --deep --sign "$SIGN_IDENTITY" "$APP_PATH"
  codesign --verify --deep --strict "$APP_PATH"
else
  echo "warning: no Apple Development certificate found; installing ad-hoc build (privacy approvals will reset)" >&2
fi

WAS_RUNNING=0
if pgrep -f "$TARGET_PATH/Contents/MacOS/" >/dev/null; then
  WAS_RUNNING=1
  osascript -e 'quit app "DynamicNotch"' >/dev/null 2>&1 || true
  for _ in 1 2 3 4 5; do pgrep -f "$TARGET_PATH/Contents/MacOS/" >/dev/null || break; sleep 1; done
  pkill -TERM -f "$TARGET_PATH/Contents/MacOS/" 2>/dev/null || true
fi

# Move the old copy to the Trash (restorable) instead of deleting it.
remove_old() {
  local sudo_cmd="${1:-}"   # "sudo" or empty; bash 3.2 + set -u rejects empty arrays
  if [[ -e "$TARGET_PATH" ]]; then
    if command -v trash >/dev/null; then
      $sudo_cmd trash "$TARGET_PATH"
    else
      $sudo_cmd mv "$TARGET_PATH" "$HOME/.Trash/$APP_NAME.$(date +%Y%m%d-%H%M%S)"
    fi
  fi
}

echo "Installing to $TARGET_PATH..."
if [[ ! -d "$INSTALL_DIR" && -w "$(dirname "$INSTALL_DIR")" ]]; then
  mkdir -p "$INSTALL_DIR"
fi

if [[ -d "$INSTALL_DIR" && -w "$INSTALL_DIR" ]]; then
  remove_old
  ditto "$APP_PATH" "$TARGET_PATH"
else
  sudo mkdir -p "$INSTALL_DIR"
  remove_old sudo
  sudo ditto "$APP_PATH" "$TARGET_PATH"
fi

echo "Installed: $TARGET_PATH"

if [[ "$WAS_RUNNING" == 1 || "${LAUNCH:-1}" == 1 ]]; then
  open "$TARGET_PATH"
fi
