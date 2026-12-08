# Changelog

All notable changes to MacDatePicker are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- The package, with a rules target that builds on Linux and a control target for macOS. Neither
  holds the date picker yet.
- Selection rules in the rules target: the allowed dates from `minDate` and `maxDate`, clamping, and a range as `dateValue` plus `timeInterval`.
- Month navigation: the months before and after, and the month of today or the selection, kept inside the allowed dates.
- The clock face model: hand angles, hour numerals in the locale's digits and the AM/PM symbol.
- The typing field's segments for every element set, in the locale's order, and stepping one segment with wrap-around inside the allowed dates.
- The parity lists in `docs/parity`: every public member of the native macOS and iOS date controls, read from Apple's documentation, all pending, with a test that rejects a malformed or repeated entry.
