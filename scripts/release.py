#!/usr/bin/env python3
"""The checks of the Release workflow, and the notes of a release from CHANGELOG.md (#15).

  release.py check --version X.Y.Z [--dry-run] [--changelog FILE] [--notes FILE] [--branch REF]
  release.py tag --version X.Y.Z [--remote NAME]

A release is a signed tag `X.Y.Z` on the default branch with its section of CHANGELOG.md, as
AGENTS.md records. `check` fails unless:

- the version is a SemVer `MAJOR.MINOR.PATCH` with no prefix and no leading zero;
- it is greater than every version tag of the repository (the tag `X.Y.Z` itself is not counted,
  as the workflow runs after it is pushed);
- the commit that is checked out is on `--branch` (default `origin/main`);
- CHANGELOG.md has a section `## [X.Y.Z] - YYYY-MM-DD` with text in it;
- no tracked Markdown document says that the package has no release, as the tag would carry the
  sentence (#55). The dated research notes and the decision history are not read.
- no commit after the one `docs/measurements.json` names changes `Sources/MacDatePicker` or
  `Sources/MacDatePickerKit`, so the README's numbers are those of the released code (#57).

With `--dry-run` no tag exists yet, so the notes may come from `## [Unreleased]`, which a release
renames to the version. The notes are printed, or written to `--notes`.

`tag` fetches the tag `X.Y.Z` from `--remote` (default `origin`) again, in place of the one the
checkout left, and fails unless it is an annotated tag; it prints the tag object's ID, whose
signature the workflow then asks GitHub about (#50). A checkout can leave a lightweight tag where
the remote has an annotated one, so the tag is never read as the checkout left it.

The script makes no tag and no release, and changes only the local copy of the tag it fetches.
Standard library only, so it runs on Linux too.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

CHANGELOG = Path("CHANGELOG.md")
BRANCH = "origin/main"
REMOTE = "origin"
MEASUREMENTS = Path("docs/measurements.json")
# What the published measurements time and weigh: a later change here makes them stale (#57).
MEASURED = ("Sources/MacDatePicker", "Sources/MacDatePickerKit")
UNRELEASED = "Unreleased"
VERSION = re.compile(r"(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)")
# A second-level heading of Keep a Changelog: `## [Unreleased]` or `## [1.2.3] - 2026-12-31`.
HEADING = re.compile(r"^## \[(?P<name>[^\]]+)\](?P<rest>.*)$")
DATED = re.compile(r" - \d{4}-\d{2}-\d{2}")
# The link definitions that close a changelog, such as `[1.2.3]: https://...`.
LINK = re.compile(r"^\[[^\]]+\]: \S+$")
# A sentence that says the package has no release yet, or the advice that goes with one (#55).
NO_RELEASE = re.compile(
    r"\b(?:has\s+no\s+release|no\s+release\s+(?:yet|exists)|no\s+version\s+exists"
    r"|not\s+(?:yet\s+)?(?:published|released)\b|depend\s+on\s+the\s+`?main`?\s+branch)",
    re.IGNORECASE,
)
# What may say what was true before a release: the dated notes and the decision history.
HISTORY = ("docs/research/", "docs/decisions.md")

Version = tuple[int, int, int]


class ReleaseError(ValueError):
    """A version, a tag or a changelog that a release cannot use."""


def parse_version(text: str) -> Version:
    match = VERSION.fullmatch(text)
    if match is None:
        raise ReleaseError(f"{text!r} is not a version MAJOR.MINOR.PATCH, such as 1.0.0")
    major, minor, patch = (int(part) for part in match.groups())
    return (major, minor, patch)


def check_newer(version: str, tags: list[str]) -> None:
    """Fails when a version tag other than `version` itself is equal or greater."""
    wanted = parse_version(version)
    for tag in tags:
        if tag == version or VERSION.fullmatch(tag) is None:
            continue
        if parse_version(tag) >= wanted:
            raise ReleaseError(f"{version} is not greater than the existing tag {tag}")


def sections(changelog: str) -> dict[str, tuple[str, str]]:
    """Each `## [name]` section: the rest of its heading line and its text, without link definitions."""
    found: dict[str, tuple[str, str]] = {}
    name: str | None = None
    rest = ""
    lines: list[str] = []
    for line in [*changelog.splitlines(), "## [end]"]:
        heading = HEADING.match(line)
        if heading is None:
            if not LINK.match(line):
                lines.append(line)
            continue
        if name is not None:
            if name in found:
                raise ReleaseError(f"the changelog has two sections [{name}]")
            found[name] = (rest, "\n".join(lines).strip())
        name, rest, lines = heading["name"], heading["rest"], []
    return found


def notes(changelog: str, version: str, dry_run: bool) -> str:
    """The text of the version's section, or in a dry run of `## [Unreleased]` when it has none yet."""
    found = sections(changelog)
    if version in found:
        rest, text = found[version]
        if DATED.fullmatch(rest) is None:
            raise ReleaseError(f"the heading of [{version}] needs its date: ## [{version}] - YYYY-MM-DD")
        where = version
    elif dry_run and UNRELEASED in found:
        text = found[UNRELEASED][1]
        where = UNRELEASED
    else:
        raise ReleaseError(f"the changelog has no section ## [{version}] - YYYY-MM-DD")
    if not text:
        raise ReleaseError(f"the changelog section [{where}] is empty")
    return text + "\n"


def _git(*arguments: str, cwd: Path | None = None) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["git", *arguments], capture_output=True, text=True, check=False, cwd=cwd)


def annotated_tag(version: str, remote: str = REMOTE, cwd: Path | None = None) -> str:
    """The ID of the annotated tag `version` as `remote` has it, fetched again over the local one."""
    fetched = _git("fetch", "--no-tags", remote, f"+refs/tags/{version}:refs/tags/{version}", cwd=cwd)
    if fetched.returncode != 0:
        raise ReleaseError(f"the tag {version} could not be fetched from {remote}: {fetched.stderr.strip()}")
    kind = _git("cat-file", "-t", f"refs/tags/{version}", cwd=cwd)
    if kind.stdout.strip() != "tag":
        raise ReleaseError(f"the tag {version} is not an annotated, signed tag")
    return _git("rev-parse", f"refs/tags/{version}", cwd=cwd).stdout.strip()


def unreleased_claims(cwd: Path | None = None) -> list[str]:
    """`file:line: text` for each sentence of a tracked Markdown document that says no release exists."""
    listed = _git("ls-files", "-z", "--", "*.md", cwd=cwd)
    if listed.returncode != 0:
        raise ReleaseError(f"git ls-files failed: {listed.stderr.strip()}")
    root = cwd or Path.cwd()
    found: list[str] = []
    for name in filter(None, listed.stdout.split("\0")):
        if name.startswith(HISTORY):
            continue
        text = (root / name).read_text(encoding="utf-8")
        for match in NO_RELEASE.finditer(text):
            line = text.count("\n", 0, match.start()) + 1
            found.append(f"{name}:{line}: {' '.join(match.group(0).split())}")
    return found


def check_documents(cwd: Path | None = None) -> None:
    claims = unreleased_claims(cwd)
    if claims:
        raise ReleaseError("a document says the package has no release:\n  " + "\n  ".join(claims))


def check_repository(version: str, branch: str) -> None:
    tags = _git("tag", "--list")
    if tags.returncode != 0:
        raise ReleaseError(f"git tag failed: {tags.stderr.strip()}")
    check_newer(version, tags.stdout.split())
    on_branch = _git("merge-base", "--is-ancestor", "HEAD", branch)
    if on_branch.returncode != 0:
        raise ReleaseError(f"the commit to release is not on {branch}: {on_branch.stderr.strip() or 'no ancestor'}")


def check_measurements(path: Path = MEASUREMENTS, cwd: Path | None = None) -> None:
    """Fails when a commit after the measured one changes the measured sources (#57)."""
    try:
        commit = json.loads((cwd / path if cwd else path).read_text(encoding="utf-8"))["environment"]["commit"]
    except (OSError, ValueError, KeyError, TypeError) as error:
        raise ReleaseError(f"{path} names no measured commit: {error}") from error
    later = _git("log", "--format=%h", f"{commit}..HEAD", "--", *MEASURED, cwd=cwd)
    if later.returncode != 0:
        raise ReleaseError(f"git log from the measured commit {commit} failed: {later.stderr.strip()}")
    changed = later.stdout.split()
    if changed:
        raise ReleaseError(
            f"{path} was measured at {commit}, and {len(changed)} later commits change the sources "
            f"(the latest {changed[0]}): run `make measure` and `make measure-readme` at the commit to release"
        )


def main(arguments: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    check = commands.add_parser("check")
    check.add_argument("--version", required=True)
    check.add_argument("--dry-run", action="store_true")
    check.add_argument("--changelog", type=Path, default=CHANGELOG)
    check.add_argument("--notes", type=Path)
    check.add_argument("--branch", default=BRANCH)
    tag = commands.add_parser("tag")
    tag.add_argument("--version", required=True)
    tag.add_argument("--remote", default=REMOTE)
    options = parser.parse_args(arguments)
    if options.command == "tag":
        try:
            parse_version(options.version)
            print(annotated_tag(options.version, options.remote))
        except ReleaseError as error:
            print(f"release: {error}", file=sys.stderr)
            return 1
        return 0
    try:
        parse_version(options.version)
        check_repository(options.version, options.branch)
        check_documents()
        check_measurements()
        text = notes(options.changelog.read_text(encoding="utf-8"), options.version, options.dry_run)
    except (ReleaseError, OSError) as error:
        print(f"release: {error}", file=sys.stderr)
        return 1
    if options.notes is None:
        sys.stdout.write(text)
    else:
        options.notes.write_text(text, encoding="utf-8")
    kind = "dry run, nothing is published" if options.dry_run else "release"
    print(f"release: {options.version} ok ({kind})", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
