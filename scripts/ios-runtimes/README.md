# Storage scripts

- Utilities for reclaiming disk space on dev machines.

## Why

- Older Xcode versions leave behind their iOS runtimes, each consuming several GB.
- In most cases we only need the latest runtime matching the installed Xcode version.
- Deleting older runtimes can free up 50–100 GB, depending on the number of runtimes.

## cleanup_old_ios_runtimes.sh

- Deletes iOS simulator runtimes older than a given version.
- Also removes orphaned simulators that can no longer boot (`xcrun simctl delete unavailable`).
- Requires: Xcode (`xcrun`) and `jq`.

```bash
# Show what would be deleted (safe, deletes nothing)
./scripts/cleanup_old_ios_runtimes.sh --min-ios-version 26.5 --dry-run

# Actually delete
./scripts/cleanup_old_ios_runtimes.sh --min-ios-version 26.5
```

- `--min-ios-version <version>` — required; e.g. `26.5` deletes all runtimes below 26.5.
- `--dry-run` — preview only; skips deletion and simulator cleanup.
