# Changelog

## [Unreleased]

- Added an "outdated since" metric: how long a newer version than the locked one has been available. It is exposed as the `outdated_since` / `outdated_in_days` JSON fields and an `outdated` sort column.
- The plaintext table has a new layout: a two-row header groups the version and date columns under "Current" and "Latest", and the new "Since" and "Years" columns under "Outdated". The "Versions", "Days" and "Years" columns are replaced by a single "Libyears" column. The JSON output is unchanged apart from the new fields.
- The default sort is now `outdated,name` (was `libyear,name`).
- Added a "Total time outdated" summary line, and `total_outdated_days` / `total_outdated_years` to the JSON summary.
- When calculating the "versions behind" numbers, we now count all the platform specific versions of the same release as just _one_ version, not one version per platform.

## [0.4.0] - 2026-11-06

### Fixed

- Fixed compatibility between the `gems` gem v2 and v3, which caused the cache to be unreadable, and libyear exiting without result or output.

## [0.3.0] - 2026-09-02

### Fixed

- Prereleases are now excluded from the version distance and freshness gap when the installed version is stable, so a beta published above the latest stable release no longer inflates the report.

## [0.2.0] - 2026-08-19

### Added

- The report can now be generated in JSON with the `--format json` flag
- The `--sort` flag orders the output by column values (default: `libyear,name`)
- The `--[no-]indirect` flag includes (default) or excludes indirect dependencies in the output
- A library API (`LibyearRb::Runner`) has been extracted for programmatic/scripting use

### Changed

- All results are now sent to formatters, so the report can include both outdated and up-to-date gems
- Gem version metadata is fetched in parallel with per-host worker pools

### Fixed

- When `XDG_CACHE_HOME` is set, the cache directory resolves as a `Pathname` instead of a `String`
- Fetch failures are rescued per dependency, so one error no longer crashes the report

## [0.1.0] - 2026-01-09

### Added

- Initial release of libyear-rb
- Analyze Gemfile.lock to measure dependency freshness in libyears
- Report versions behind (release count) and days/years behind for each dependency
- Support for any RubyGems.org-compatible gem server (private gem servers, mirrors, etc.)
- Historical analysis with `--as-of` flag to analyze dependencies as of a specific date
- Caching of gem metadata to minimize network requests (24-hour TTL)
