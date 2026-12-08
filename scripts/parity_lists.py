#!/usr/bin/env python3
"""Reads Apple's documentation JSON for the date controls and writes the parity lists.

    python3 -I scripts/parity_lists.py CACHE_DIR [OUT_DIR]
    python3 -I scripts/parity_lists.py --report

`--report` reads nothing from the network: it prints each member of docs/parity/macos.json that
MacDatePicker does not offer, with its status and its reason.

Writes docs/parity/macos.json and docs/parity/ios.json (or OUT_DIR/*.json). Each page is read from
https://developer.apple.com/tutorials/data/documentation/<path>.json and kept in CACHE_DIR, a
folder outside the repository, so a second run reads nothing from the network. A new member has
the status «pending», and a member already in the file keeps its status and its reason: the script
does not know what the package implements. A pending member of macos.json fails
`ParitySupersetTests` until a person records it as offered, as an exception or as missing.
ios.json is documentation only: no test asks for an iOS member. Python's standard library only.
"""
import argparse
import concurrent.futures
import json
import os
import sys
import time
from http import HTTPStatus
import urllib.error
import urllib.parse
import urllib.request

BASE = "https://developer.apple.com/tutorials/data"
WEB = "https://developer.apple.com"
# Six pages at a time, four tries each with a doubling pause, thirty seconds for one page.
WORKERS = 6
ATTEMPTS = 4
TIMEOUT_SECONDS = 30
_ARGUMENTS = argparse.ArgumentParser(usage=__doc__)
_ARGUMENTS.add_argument("cache", nargs="?")
_ARGUMENTS.add_argument("--report", action="store_true")
_ARGUMENTS.add_argument("out", nargs="?", default=os.path.join(os.path.dirname(__file__), "..", "docs", "parity"))
_PARSED = _ARGUMENTS.parse_args()
CACHE, OUT = _PARSED.cache, _PARSED.out
if not CACHE and not _PARSED.report:
    _ARGUMENTS.error("CACHE_DIR is needed unless --report is given")
OFFERED = "offered"

MACOS_ROOTS = [
    "appkit/nsdatepicker",
    "appkit/nsdatepickercell",
    "appkit/nsdatepickercelldelegate",
    "swiftui/datepicker",
    "swiftui/datepickercomponents",
    "swiftui/datepickerstyle",
    "swiftui/defaultdatepickerstyle",
    "swiftui/compactdatepickerstyle",
    "swiftui/fielddatepickerstyle",
    "swiftui/graphicaldatepickerstyle",
    "swiftui/stepperfielddatepickerstyle",
    "swiftui/view/datepickerstyle(_:)",
]
IOS_ROOTS = [
    "uikit/uidatepicker",
    "uikit/uidatepickerstyle",
    "uikit/uicalendarview",
    "uikit/uicalendarviewdelegate",
    "uikit/uicalendarselection",
    "uikit/uicalendarselectionsingledate",
    "uikit/uicalendarselectionsingledatedelegate",
    "uikit/uicalendarselectionmultidate",
    "uikit/uicalendarselectionmultidatedelegate",
    "uikit/uicalendarselectionweekofyear",
    "uikit/uicalendarselectionweekofyeardelegate",
    "swiftui/multidatepicker",
    "swiftui/wheeldatepickerstyle",
    "swiftui/datepickerstyle/wheel",
]
OVERLOAD_GROUP = "::OverloadGroup"
KEPT_FIELDS = ("status", "reason")
# Roots that are members of a type the list does not hold get their owner's name.
ROOT_NAMES = {
    "swiftui/view/datepickerstyle(_:)": "View.datePickerStyle(_:)",
    "swiftui/datepickerstyle/wheel": "DatePickerStyle.wheel",
}


def fetch(path):
    path = path.strip("/").lower()
    file = os.path.join(CACHE, path.replace("/", "__") + ".json")
    if os.path.exists(file):
        with open(file) as handle:
            return json.load(handle)
    url = f"{BASE}/documentation/{urllib.parse.quote(path)}.json"
    for attempt in range(ATTEMPTS):
        try:
            with urllib.request.urlopen(url, timeout=TIMEOUT_SECONDS) as response:
                data = json.load(response)
            with open(file, "w") as handle:
                json.dump(data, handle)
            return data
        except urllib.error.HTTPError as error:
            if error.code == HTTPStatus.NOT_FOUND:
                return None
            time.sleep(2**attempt)  # timing-independent: a retry backoff for the network
        except Exception:
            time.sleep(2**attempt)  # timing-independent: a retry backoff for the network
    raise RuntimeError(f"cannot read {url}")


def declaration(page):
    for section in page.get("primaryContentSections", []):
        if section.get("kind") == "declarations":
            parts = []
            for item in section["declarations"]:
                parts.append("".join(token["text"] for token in item["tokens"]))
            return "\n".join(parts)
    fragments = page.get("metadata", {}).get("fragments")
    return "".join(token["text"] for token in fragments) if fragments else ""


def availability(page):
    result = {}
    for platform in page.get("metadata", {}).get("platforms", []):
        entry = {"introduced": platform.get("introducedAt")}
        if platform.get("deprecated") or platform.get("deprecatedAt"):
            entry["deprecated"] = platform.get("deprecatedAt")
        if platform.get("beta"):
            entry["beta"] = True
        result[platform["name"]] = entry
    return result


def entry(path, page):
    meta = page.get("metadata", {})
    return {
        "symbol": meta.get("title"),
        "kind": meta.get("symbolKind") or meta.get("role"),
        "declaration": declaration(page),
        "url": f"{WEB}/documentation/{path}",
        "availability": availability(page),
        "macOS": "macOS" in availability(page),
        "status": "pending",
    }


def members(page, root):
    """The documented members of a type: every symbol the page names whose URL lies under the
    type's own path. Reading all references, not only the topics, finds the overloads that a
    topic shows as one entry, such as the initializers of SwiftUI's DatePicker."""
    found = []
    for reference in page.get("references", {}).values():
        url = reference.get("url", "")
        if reference.get("kind") == "symbol" and url.lower().startswith(f"/documentation/{root}/"):
            found.append(url[len("/documentation/") :].lower())
    return sorted(set(found))


def collect(roots, owner_filter=None):
    paths = []
    parents = {}
    queue = [(root, root) for root in roots]
    seen = set()
    while queue:
        path, root = queue.pop(0)
        if path in seen:
            continue
        seen.add(path)
        page = fetch(path)
        if page is None:
            print(f"missing: {path}", file=sys.stderr)
            continue
        paths.append(path)
        for member in members(page, root):
            queue.append((member, root))
    for path in paths:
        outer = path.rsplit("/", 1)[0]
        if outer in paths:
            parents[path] = outer
    with concurrent.futures.ThreadPoolExecutor(max_workers=WORKERS) as pool:
        pages = dict(zip(paths, pool.map(fetch, paths)))
    names = {}

    def qualified(path):
        if path in names:
            return names[path]
        title = pages[path].get("metadata", {}).get("title")
        parent = parents.get(path)
        if parent is None:
            name = ROOT_NAMES.get(path, title)
        else:
            outer = qualified(parent)
            name = title if title.startswith(outer.split("<")[0] + ".") else f"{outer}.{title}"
        names[path] = name
        return name

    entries = []
    for path in paths:
        # An overload group is Apple's summary page of overloads that repeats one of them.
        if pages[path].get("metadata", {}).get("externalID", "").endswith(OVERLOAD_GROUP):
            continue
        made = entry(path, pages[path])
        made["symbol"] = qualified(path)
        if owner_filter and not owner_filter(made):
            continue
        entries.append(made)
    return sorted(entries, key=lambda made: made["url"])


def report():
    """Prints the members of the macOS list that the package does not offer."""
    with open(os.path.join(OUT, "macos.json")) as handle:
        listed = json.load(handle)["members"]
    for member in listed:
        if member["status"] != OFFERED:
            print(f"{member['status']}: {member['symbol']}: {member.get('reason', 'no reason recorded')}")
    print(f"{sum(member['status'] == OFFERED for member in listed)} of {len(listed)} members offered")


def main():
    if _PARSED.report:
        return report()
    os.makedirs(CACHE, exist_ok=True)
    macos = collect(MACOS_ROOTS, lambda made: made["macOS"])
    ios = collect(IOS_ROOTS)
    for name, entries in (("macos", macos), ("ios", ios)):
        # A rerun keeps the status already recorded for a member, found by its URL.
        target = os.path.join(OUT, f"{name}.json")
        if os.path.exists(target):
            with open(target) as handle:
                kept = {member["url"]: member for member in json.load(handle)["members"]}
            for made in entries:
                # A rerun keeps what a person recorded: the status, and the reason beside it.
                made.update({key: kept[made["url"]][key] for key in KEPT_FIELDS if key in kept.get(made["url"], {})})
        document = {
            "source": f"{BASE}/documentation/<path>.json",
            "roots": [f"{WEB}/documentation/{root}" for root in (MACOS_ROOTS if name == "macos" else IOS_ROOTS)],
            "members": entries,
        }
        with open(target, "w") as handle:
            json.dump(document, handle, indent=2, ensure_ascii=False)
            handle.write("\n")
        print(name, len(entries))


main()
