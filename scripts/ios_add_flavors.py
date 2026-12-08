#!/usr/bin/env python3
"""Adds iOS build configurations + schemes for the dev / staging / prod flavours.

Flutter expects, for `flutter build ios --flavor dev`:
  * build configurations named  Debug-dev, Release-dev, Profile-dev
  * a shared scheme named       dev
This script copies the existing Debug/Release/Profile configurations for every flavour,
sets the bundle id + display name per flavour, and writes the schemes.
It is idempotent: running it twice changes nothing. (Normally done by hand in Xcode;
scripted here so the change is reviewable and repeatable without a Mac.)

Usage:  python3 scripts/ios_add_flavors.py
"""
import hashlib
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent / "ios"
PBX = ROOT / "Runner.xcodeproj" / "project.pbxproj"
SCHEMES = ROOT / "Runner.xcodeproj" / "xcshareddata" / "xcschemes"

BASE_BUNDLE_ID = "com.fieldpulse.app"
FLAVORS = {
    "dev": {"suffix": ".dev", "name": "FieldPulse Dev"},
    "staging": {"suffix": ".staging", "name": "FieldPulse Staging"},
    "prod": {"suffix": "", "name": "FieldPulse"},
}
BUILD_TYPES = ["Debug", "Release", "Profile"]


def new_id(seed: str) -> str:
    """Stable 24-char hex id (Xcode object ids), derived from a seed so reruns match."""
    return hashlib.md5(seed.encode()).hexdigest()[:24].upper()


def main() -> None:
    text = PBX.read_text()

    # Rename the default bundle id created by `flutter create`.
    text = text.replace("com.fieldpulse.fieldpulse", BASE_BUNDLE_ID)

    section = re.search(
        r"/\* Begin XCBuildConfiguration section \*/\n(.*?)/\* End XCBuildConfiguration section \*/",
        text, re.S)
    body = section.group(1)
    blocks = re.findall(r"(\t\t([0-9A-F]{24}) /\* (\w[\w-]*) \*/ = \{\n.*?\n\t\t\};\n)", body, re.S)
    by_id = {bid: (block, name) for block, bid, name in blocks}

    lists = re.findall(
        r"(\t\t([0-9A-F]{24}) /\* Build configuration list for (\w+) \"(\w+)\" \*/ = \{\n"
        r"\t\t\tisa = XCConfigurationList;\n\t\t\tbuildConfigurations = \(\n(.*?)\t\t\t\);)",
        text, re.S)

    new_blocks = []
    for full, list_id, kind, owner, entries in lists:
        ids = re.findall(r"([0-9A-F]{24}) /\* (\w+) \*/", entries)
        additions = []
        for bt in BUILD_TYPES:
            src = next((i for i, n in ids if n == bt), None)
            if src is None:
                continue
            block, _ = by_id[src]
            for flavor, cfg in FLAVORS.items():
                cname = f"{bt}-{flavor}"
                if f"/* {cname} */" in entries:
                    continue  # already added
                cid = new_id(f"{list_id}-{cname}")
                nb = block.replace(f"{src} /* {bt} */", f"{cid} /* {cname} */")
                nb = nb.replace(f"name = {bt};", f"name = {cname};")
                if owner == "Runner" and kind == "PBXNativeTarget":
                    bid = BASE_BUNDLE_ID + cfg["suffix"]
                    nb = re.sub(r"PRODUCT_BUNDLE_IDENTIFIER = [^;]+;",
                                f"PRODUCT_BUNDLE_IDENTIFIER = {bid};", nb)
                    nb = nb.replace("buildSettings = {",
                                    "buildSettings = {\n\t\t\t\tAPP_DISPLAY_NAME = \"%s\";\n"
                                    "\t\t\t\tFP_FLAVOR = %s;" % (cfg["name"], flavor), 1)
                if owner == "RunnerTests":
                    nb = re.sub(r"PRODUCT_BUNDLE_IDENTIFIER = [^;]+;",
                                f"PRODUCT_BUNDLE_IDENTIFIER = {BASE_BUNDLE_ID}{cfg['suffix']}.RunnerTests;", nb)
                new_blocks.append(nb)
                additions.append(f"\t\t\t\t{cid} /* {cname} */,\n")
        if additions:
            new_full = full.replace(entries, entries + "".join(additions))
            text = text.replace(full, new_full)

    if new_blocks:
        text = text.replace("/* End XCBuildConfiguration section */",
                            "".join(new_blocks) + "/* End XCBuildConfiguration section */")

    # Default (un-flavoured) Runner configs also need a display name.
    text = re.sub(r"(buildSettings = \{\n)(?!\t\t\t\tAPP_DISPLAY_NAME)(?=(?:(?!\};).)*?PRODUCT_BUNDLE_IDENTIFIER = com\.fieldpulse\.app;)",
                  r"\1\t\t\t\tAPP_DISPLAY_NAME = FieldPulse;\n", text, flags=re.S)
    PBX.write_text(text)

    base = (SCHEMES / "Runner.xcscheme").read_text()
    for flavor in FLAVORS:
        s = base
        for bt in BUILD_TYPES:
            s = s.replace(f'buildConfiguration = "{bt}"', f'buildConfiguration = "{bt}-{flavor}"')
        (SCHEMES / f"{flavor}.xcscheme").write_text(s)
    print("iOS flavours ready:", ", ".join(FLAVORS))


if __name__ == "__main__":
    main()
