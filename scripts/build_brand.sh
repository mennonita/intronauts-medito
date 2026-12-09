#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

usage() {
  cat <<'EOF'
Usage:
  ./scripts/build_brand.sh <casa-tibet|intronauts> <android|ios> <dev|prod> [--bundle] [--dry-run]

Arguments:
  brand       casa-tibet | intronauts
  platform    android | ios
  env         dev | prod

Options:
  --bundle    Build store bundle (Android AAB / iOS IPA) instead of APK / unsigned iOS app
  --dry-run   Validate arguments, Firebase pre-flight, and print resolved build command without executing
  -h, --help  Show this help message

Optional environment variables:
  FIREBASE_ENABLED=true|false   Enable Firebase (default: false; required config enforced in prod)
  DART_DEFINE_FILE=<path>       Optional JSON file passed via --dart-define-from-file
  FLUTTER_NO_PUB=true|false     Pass --no-pub to flutter build (default: false)
  IOS_CODESIGN=true|false       Enable code signing for non-bundle iOS builds (default: false)
EOF
}

if [ "$#" -eq 0 ]; then
  usage >&2
  exit 2
fi

for arg in "$@"; do
  if [ "${arg}" = "-h" ] || [ "${arg}" = "--help" ]; then
    usage
    exit 0
  fi
done

if [ "$#" -lt 3 ]; then
  echo "Error: expected at least 3 positional arguments: <brand> <platform> <env>." >&2
  usage >&2
  exit 2
fi

BRAND_ARG="$1"
PLATFORM_ARG="$2"
ENV_ARG="$3"
shift 3

BUNDLE=false
DRY_RUN=false

while [ "$#" -gt 0 ]; do
  case "$1" in
    --bundle)
      BUNDLE=true
      ;;
    --dry-run)
      DRY_RUN=true
      ;;
    *)
      echo "Error: unknown option '$1'." >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

case "${BRAND_ARG}" in
  casa-tibet)
    BRAND_DISPLAY="Casa Tíbet"
    BRAND_DEFINE="casa_tibet"
    ANDROID_BRAND="casaTibet"
    BASE_BUNDLE_ID="mx.casatibet.app"
    APP_LINK_HOST="casatibet.org.mx"
    IOS_SCHEME="CasaTibet"
    IOS_XCCONFIG="BrandCasaTibet.xcconfig"
    IOS_FIREBASE_PLIST="GoogleService-Info-CasaTibet.plist"
    ENV_PREFIX="CASA_TIBET"
    ;;
  intronauts)
    BRAND_DISPLAY="Intronauts"
    BRAND_DEFINE="intronauts"
    ANDROID_BRAND="intronauts"
    BASE_BUNDLE_ID="app.intronauts.mobile"
    APP_LINK_HOST="intronauts.app"
    IOS_SCHEME="Intronauts"
    IOS_XCCONFIG="BrandIntronauts.xcconfig"
    IOS_FIREBASE_PLIST="GoogleService-Info-Intronauts.plist"
    ENV_PREFIX="INTRONAUTS"
    ;;
  *)
    echo "Error: invalid brand '${BRAND_ARG}'. Expected 'casa-tibet' or 'intronauts'." >&2
    exit 2
    ;;
esac

case "${PLATFORM_ARG}" in
  android|ios)
    ;;
  *)
    echo "Error: invalid platform '${PLATFORM_ARG}'. Expected 'android' or 'ios'." >&2
    exit 2
    ;;
esac

case "${ENV_ARG}" in
  dev)
    ENV_CAP="Dev"
    BUILD_MODE_FLAG="--debug"
    ;;
  prod)
    ENV_CAP="Prod"
    BUILD_MODE_FLAG="--release"
    ;;
  *)
    echo "Error: invalid environment '${ENV_ARG}'. Expected 'dev' or 'prod'." >&2
    exit 2
    ;;
esac

FLAVOR="${ANDROID_BRAND}${ENV_CAP}"
EFFECTIVE_BUNDLE_ID="${BASE_BUNDLE_ID}"
if [ "${PLATFORM_ARG}" = "android" ] && [ "${ENV_ARG}" = "dev" ]; then
  EFFECTIVE_BUNDLE_ID="${BASE_BUNDLE_ID}.dev"
fi

FIREBASE_ENABLED_VALUE="${FIREBASE_ENABLED:-false}"
FLUTTER_NO_PUB_VALUE="${FLUTTER_NO_PUB:-false}"
IOS_CODESIGN_VALUE="${IOS_CODESIGN:-false}"
DART_DEFINE_FILE_VALUE="${DART_DEFINE_FILE:-}"

is_placeholder_value() {
  local raw="${1:-}"
  local lower
  lower="$(printf '%s' "${raw}" | tr '[:upper:]' '[:lower:]')"
  if [ -z "${lower}" ]; then
    return 0
  fi
  case "${lower}" in
    mock-*|*placeholder*|ci-stub*|test)
      return 0
      ;;
  esac
  return 1
}

has_valid_dart_define_firebase() {
  local api_key_var="${ENV_PREFIX}_FIREBASE_API_KEY"
  local app_id_var="${ENV_PREFIX}_FIREBASE_APP_ID"
  local sender_var="${ENV_PREFIX}_FIREBASE_MESSAGING_SENDER_ID"
  local project_var="${ENV_PREFIX}_FIREBASE_PROJECT_ID"
  local api_key="${!api_key_var:-}"
  local app_id="${!app_id_var:-}"
  local sender="${!sender_var:-}"
  local project="${!project_var:-}"

  if is_placeholder_value "${api_key}" || is_placeholder_value "${app_id}" || is_placeholder_value "${sender}" || is_placeholder_value "${project}"; then
    return 1
  fi
  return 0
}

FIREBASE_CONFIG_STATUS="not-found"
FIREBASE_CONFIG_PATH=""

if [ "${PLATFORM_ARG}" = "android" ]; then
  for candidate in \
    "android/app/src/${FLAVOR}/google-services.json" \
    "android/app/src/${ANDROID_BRAND}/${ENV_ARG}/google-services.json" \
    "android/app/src/${ANDROID_BRAND}/google-services.json"
  do
    if [ -f "${REPO_ROOT}/${candidate}" ]; then
      FIREBASE_CONFIG_PATH="${candidate}"
      FIREBASE_CONFIG_STATUS="native-file"
      break
    fi
  done
  EXPECTED_FIREBASE_PATH="android/app/src/${FLAVOR}/google-services.json"
else
  if [ -f "${REPO_ROOT}/ios/Runner/${IOS_FIREBASE_PLIST}" ]; then
    FIREBASE_CONFIG_PATH="ios/Runner/${IOS_FIREBASE_PLIST}"
    FIREBASE_CONFIG_STATUS="native-file"
  fi
  EXPECTED_FIREBASE_PATH="ios/Runner/${IOS_FIREBASE_PLIST}"
fi

if [ "${FIREBASE_CONFIG_STATUS}" = "not-found" ] && has_valid_dart_define_firebase; then
  FIREBASE_CONFIG_STATUS="dart-defines"
fi

if [ "${FIREBASE_CONFIG_STATUS}" = "not-found" ]; then
  if [ "${ENV_ARG}" = "prod" ] && [ "${FIREBASE_ENABLED_VALUE}" = "true" ]; then
    echo "Error: FIREBASE_ENABLED=true in prod requires real brand-scoped Firebase credentials for ${BRAND_DISPLAY} (${EFFECTIVE_BUNDLE_ID})." >&2
    echo "Place the file at '${EXPECTED_FIREBASE_PATH}' (never commit it to git) or export ${ENV_PREFIX}_FIREBASE_{API_KEY,APP_ID,MESSAGING_SENDER_ID,PROJECT_ID}." >&2
    exit 1
  elif [ "${ENV_ARG}" = "dev" ]; then
    echo "[WARN] Firebase config not found for ${FLAVOR} (expected '${EXPECTED_FIREBASE_PATH}'). Continuing dev build cleanly." >&2
  else
    echo "[INFO] Firebase config not found for ${FLAVOR}; continuing with FIREBASE_ENABLED=${FIREBASE_ENABLED_VALUE}." >&2
  fi
fi

CMD=(flutter build)
if [ "${PLATFORM_ARG}" = "android" ]; then
  if [ "${BUNDLE}" = true ]; then
    CMD+=(appbundle)
  else
    CMD+=(apk)
  fi
  CMD+=(--flavor "${FLAVOR}" "${BUILD_MODE_FLAG}")
else
  if [ "${BUNDLE}" = true ]; then
    CMD+=(ipa "${BUILD_MODE_FLAG}" --export-options-plist=ios/exportOptions.plist)
  else
    CMD+=(ios "${BUILD_MODE_FLAG}")
    if [ "${IOS_CODESIGN_VALUE}" != "true" ]; then
      CMD+=(--no-codesign)
    fi
  fi
fi

CMD+=(
  "--dart-define=BRAND=${BRAND_DEFINE}"
  "--dart-define=FIREBASE_ENABLED=${FIREBASE_ENABLED_VALUE}"
)

if [ -n "${DART_DEFINE_FILE_VALUE}" ]; then
  CMD+=("--dart-define-from-file=${DART_DEFINE_FILE_VALUE}")
fi

if [ "${FLUTTER_NO_PUB_VALUE}" = "true" ]; then
  CMD+=(--no-pub)
fi

printf '=== Multi-Brand Build Plan ===\n'
printf 'Brand:          %s (%s)\n' "${BRAND_DISPLAY}" "${BRAND_ARG}"
printf 'Platform:       %s\n' "${PLATFORM_ARG}"
printf 'Environment:    %s\n' "${ENV_ARG}"
printf 'Flavor:         %s\n' "${FLAVOR}"
printf 'Bundle ID:      %s\n' "${EFFECTIVE_BUNDLE_ID}"
printf 'App Link Host:  %s\n' "${APP_LINK_HOST}"
printf 'Brand Define:   BRAND=%s\n' "${BRAND_DEFINE}"
printf 'Firebase:       enabled=%s status=%s' "${FIREBASE_ENABLED_VALUE}" "${FIREBASE_CONFIG_STATUS}"
if [ -n "${FIREBASE_CONFIG_PATH}" ]; then
  printf ' (%s)' "${FIREBASE_CONFIG_PATH}"
fi
printf '\n'
if [ "${PLATFORM_ARG}" = "ios" ]; then
  printf 'iOS Scheme:     %s\n' "${IOS_SCHEME}"
  printf 'iOS xcconfig:   ios/Flutter/%s (via ios/Flutter/BrandActive.xcconfig)\n' "${IOS_XCCONFIG}"
fi
printf 'Command:        '
printf '%q ' "${CMD[@]}"
printf '\n'

if [ "${DRY_RUN}" = true ]; then
  echo "[DRY-RUN] Validation passed; skipping build execution."
  exit 0
fi

cd "${REPO_ROOT}"

if [ "${PLATFORM_ARG}" = "ios" ]; then
  BRAND_ACTIVE_FILE="${REPO_ROOT}/ios/Flutter/BrandActive.xcconfig"
  BRAND_ACTIVE_BACKUP="$(mktemp)"
  cp "${BRAND_ACTIVE_FILE}" "${BRAND_ACTIVE_BACKUP}"
  restore_brand_active() {
    if [ -f "${BRAND_ACTIVE_BACKUP}" ]; then
      cp "${BRAND_ACTIVE_BACKUP}" "${BRAND_ACTIVE_FILE}"
      rm -f "${BRAND_ACTIVE_BACKUP}"
    fi
  }
  trap restore_brand_active EXIT

  cat > "${BRAND_ACTIVE_FILE}" <<EOF
// Activado temporalmente por scripts/build_brand.sh para ${BRAND_DISPLAY}.
#include "${IOS_XCCONFIG}"
EOF
fi

"${CMD[@]}"
