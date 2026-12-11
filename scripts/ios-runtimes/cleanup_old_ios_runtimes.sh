#!/bin/bash
#
# cleanup_old_ios_runtimes.sh
# Deletes iOS simulator runtimes whose version is older than the given minimum.
#
# How it works:
# list runtimes via `xcrun simctl runtime list -j`, then
# delete every runtime that is deletable and has a version < --min-ios-version.
# Individual delete failures are reported but do not abort the run.
# Afterwards, simulators left orphaned by the deleted runtimes are cleaned up
# via `xcrun simctl delete unavailable` (skipped with --dry-run).
#
# Usage:
#   ./cleanup_old_ios_runtimes.sh --min-ios-version <version> [--dry-run]
#
# Example:
#   ./cleanup_old_ios_runtimes.sh --min-ios-version 26.5
#
# Requires: Xcode command line tools (xcrun) and jq.

set -euo pipefail

SCRIPT_NAME="$(basename "$0")"

usage() {
    echo "Usage: ${SCRIPT_NAME} --min-ios-version <version> [--dry-run]"
    echo ""
    echo "Options:"
    echo "  --min-ios-version <version>  Delete runtimes with an iOS version below this (e.g. 26.5). Required."
    echo "  --dry-run                    Only show what would be deleted, delete nothing."
    echo "  -h, --help                   Show this help."
    echo ""
    echo "After deleting runtimes, simulators that can no longer boot are removed"
    echo "(xcrun simctl delete unavailable). This is skipped with --dry-run."
}

die() {
    echo "${SCRIPT_NAME}: error: $*" >&2
    exit 1
}

# Remove simulators that can no longer boot because their runtime is gone.
cleanup_unavailable_sims() {
    echo "Cleaning up simulators that can no longer boot (xcrun simctl delete unavailable)..."
    if xcrun simctl delete unavailable; then
        echo "Orphaned simulators removed."
    else
        echo "WARNING: failed to clean up unavailable simulators, continuing..." >&2
    fi
}

MIN_IOS_VERSION=""
DRY_RUN="false"

while [ $# -gt 0 ]; do
    case "$1" in
        --min-ios-version)
            [ "$#" -ge 2 ] || die "--min-ios-version requires a value"
            MIN_IOS_VERSION="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN="true"
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            die "unknown option: $1 (see --help)"
            ;;
    esac
done

[ -n "${MIN_IOS_VERSION}" ] || die "--min-ios-version is required (see --help)"
[[ "${MIN_IOS_VERSION}" =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "--min-ios-version must be numeric, got '${MIN_IOS_VERSION}'"

command -v xcrun >/dev/null 2>&1 || die "xcrun not found - is Xcode installed?"
command -v jq >/dev/null 2>&1 || die "jq not found - install it first (brew install jq)"

# List current runtimes as JSON. Failures leave us with an empty runtime set,
# same as the ansible role's `failed_when: false` + `default('{}')`.
RUNTIMES_JSON="$(xcrun simctl runtime list -j 2>/dev/null || echo '{}')"

echo "Installed simulator runtimes:"
echo "${RUNTIMES_JSON}" | jq -r 'to_entries[] | "  \(.key) (version \(.value.version // "?"), deletable: \(.value.deletable // false))"' 2>/dev/null || echo "  <none>"
echo ""
if [ "${DRY_RUN}" = "true" ]; then
    echo "Dry run - listing runtimes with version < ${MIN_IOS_VERSION} (nothing will be deleted)..."
else
    echo "Removing runtimes with version < ${MIN_IOS_VERSION}..."
fi

# Pick deletable runtimes strictly older than the minimum version.
OLD_RUNTIME_KEYS="$(echo "${RUNTIMES_JSON}" | jq -r --argjson min "${MIN_IOS_VERSION}" '
    to_entries
    | map(select(
        (.value.version != null)
        and ((.value.version | tonumber) < $min)
        and ((.value.deletable // false) == true)
      ))
    | from_entries
    | keys[]
')"

if [ -z "${OLD_RUNTIME_KEYS}" ]; then
    echo "Nothing to do - no deletable simulator runtimes older than ${MIN_IOS_VERSION}."
    if [ "${DRY_RUN}" != "true" ]; then
        cleanup_unavailable_sims
    fi
    exit 0
fi

DELETED=0
FAILED=0
while IFS= read -r key; do
    [ -n "${key}" ] || continue
    version="$(echo "${RUNTIMES_JSON}" | jq -r --arg k "${key}" '.[$k].version // "?"')"

    if [ "${DRY_RUN}" = "true" ]; then
        echo "[dry-run] Would delete ${key} (version ${version})"
        continue
    fi

    echo "Deleting ${key} (version ${version})..."
    if xcrun simctl runtime delete "${key}"; then
        DELETED=$((DELETED + 1))
    else
        echo "WARNING: failed to delete ${key}, continuing..." >&2
        FAILED=$((FAILED + 1))
    fi
done <<< "${OLD_RUNTIME_KEYS}"

if [ "${DRY_RUN}" = "true" ]; then
    echo "Dry run complete - nothing was deleted."
else
    cleanup_unavailable_sims
    echo "Done - deleted ${DELETED} runtime(s), ${FAILED} failure(s)."
fi
