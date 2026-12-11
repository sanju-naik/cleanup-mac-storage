# macOS Storage Cleanup for iOS Developers

A collection of utility scripts to reclaim disk space on your Mac by cleaning up unused Xcode components, iOS runtimes, build artifacts, caches, and other development-related files.

## Why this repository?

As iOS developers, we frequently install and upgrade Xcode, download simulator runtimes, and work across multiple projects. Over time, this leaves behind unused runtimes, old build artifacts, caches, and temporary files.

Eventually, **System Data starts growing, and running out of disk space becomes a recurring problem.**

Manually identifying what's safe to delete can be tedious. This repository provides a collection of utility scripts to simplify the cleanup process and potentially reclaim **50–100+ GB of storage**, depending on your setup.

## What's included?

All cleanup utilities are organized under the [`scripts/`](scripts/) directory. Each script has its own README with usage instructions and details about what it cleans up.

## Getting started

```bash
git clone https://github.com/sanju-naik/cleanup-mac-storage.git
cd cleanup-mac-storage
```

Explore the `scripts/` directory, pick the cleanup utility you need, and follow its README.

## Before you run

- Review what each script deletes by using `--dry-run` option.
- Close Xcode or Simulator when required.
- Remember that deleted build artifacts and caches may need to be regenerated.
- Avoid removing Xcode versions or runtimes you actively use.

## Contributions

Have a useful macOS or iOS development cleanup utility? Contributions are welcome! Keep scripts focused and document their cleanup behavior and safety considerations.

## License

[MIT License](LICENSE)