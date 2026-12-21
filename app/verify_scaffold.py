#!/usr/bin/env python3
"""Local consistency verifier for the Caelestia Android MVP & upstream-plugin scaffold."""

from __future__ import annotations

import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

BASE = Path(__file__).resolve().parent.parent
APP = BASE / "app"
SHIM = APP / "shim"
UPSTREAM = BASE / "upstream-shell"
CAELESTIA_LIB = BASE / "third_party/caelestia-lib"
AUDIT_JSON = BASE / "audit_data.json"

errors: list[str] = []
warnings: list[str] = []


def check_balanced(path: Path, text: str) -> None:
    token_re = re.compile(r'/\*.*?\*/|//[^\n]*|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'', re.S)
    cleaned = token_re.sub(lambda m: "\n" * m.group(0).count("\n"), text)
    stack = []
    pairs = {"}": "{", ")": "(", "]": "["}
    for i, ch in enumerate(cleaned):
        if ch in "{([":
            stack.append((ch, i))
        elif ch in "})]":
            if not stack or stack[-1][0] != pairs[ch]:
                line = cleaned[:i].count("\n") + 1
                errors.append(f"Unmatched '{ch}' in {path.relative_to(BASE)}:{line}")
                return
            stack.pop()
    if stack:
        ch, i = stack[-1]
        line = cleaned[:i].count("\n") + 1
        errors.append(f"Unclosed '{ch}' in {path.relative_to(BASE)}:{line}")


def main() -> int:
    # 1. Load audit_data.json and check all 12 Quickshell* modules + 2 Caelestia shim modules
    audit = json.loads(AUDIT_JSON.read_text(encoding="utf-8"))
    expected_qs_modules = sorted(audit["qs_imports"].keys())
    expected_caelestia_shims = ["Caelestia.Scheme", "Caelestia.Services"]

    qmldir_modules: dict[str, set[str]] = {}
    all_provided_symbols: set[str] = set()

    for qmldir in sorted(SHIM.rglob("qmldir")):
        lines = [ln.strip() for ln in qmldir.read_text(encoding="utf-8").splitlines() if ln.strip() and not ln.strip().startswith("#")]
        if not lines or not lines[0].startswith("module "):
            errors.append(f"Missing 'module' header in {qmldir.relative_to(BASE)}")
            continue
        mod_name = lines[0].split()[1]
        syms: set[str] = set()
        for ln in lines[1:]:
            parts = ln.split()
            if parts[0] == "singleton" and len(parts) >= 4:
                sym, fname = parts[1], parts[3]
            elif len(parts) >= 3:
                sym, fname = parts[0], parts[2]
            else:
                errors.append(f"Malformed qmldir entry in {qmldir.relative_to(BASE)}: {ln}")
                continue
            target = qmldir.parent / fname
            if not target.exists():
                errors.append(f"Broken qmldir link in {qmldir.relative_to(BASE)}: {sym} -> {fname}")
            syms.add(sym)
            all_provided_symbols.add(sym)
        qmldir_modules[mod_name] = syms

    # Native C++ QML types exported directly by quickshell-core / quickshell-wayland
    all_provided_symbols.update({"PanelWindow", "WlrLayershell", "WlrLayer", "WlrKeyboardFocus", "ExclusionMode"})

    missing_qs = [m for m in expected_qs_modules if m not in qmldir_modules]
    missing_cs = [m for m in expected_caelestia_shims if m not in qmldir_modules]
    if missing_qs:
        errors.append(f"Missing Quickshell shim modules: {missing_qs}")
    if missing_cs:
        errors.append(f"Missing Caelestia shim modules: {missing_cs}")

    # 2. Check Quickshell symbol coverage
    audited_symbols = [x["symbol"] for x in audit["qs_symbols"]]
    missing_symbols = [s for s in audited_symbols if s not in all_provided_symbols]
    if missing_symbols:
        warnings.append(f"Unmapped audited symbols ({len(missing_symbols)}): {missing_symbols}")

    # 3. Verify Colours.qml covers EVERY CAELESTIA_PALETTE_COLOURS entry (both palette & tPalette)
    colours_hpp = (UPSTREAM / "plugin/src/Caelestia/Scheme/colours.hpp").read_text(encoding="utf-8")
    macro_m = re.search(r"#define CAELESTIA_PALETTE_COLOURS\(X\)(.*?)(?:\n\n|\Z)", colours_hpp, re.S)
    palette_names = [m.group(1) for m in re.finditer(r"\bX\(\s*([A-Za-z0-9_]+)\s*,\s*[01]\s*\)", macro_m.group(1))]
    colours_qml = (SHIM / "Caelestia/Scheme/Colours.qml").read_text(encoding="utf-8")
    missing_palette = []
    for name in palette_names:
        hits = re.findall(rf"\bproperty\s+color\s+{re.escape(name)}\s*:", colours_qml)
        if len(hits) < 2:
            missing_palette.append(f"{name} ({len(hits)}/2)")
    if missing_palette:
        errors.append(f"Colours.qml missing palette properties: {missing_palette}")

    # 4. Check all QML, C++, Kotlin, and Java files under app/ for balanced delimiters
    qml_files = sorted(APP.rglob("*.qml"))
    cpp_files = sorted(list(APP.rglob("*.cpp")) + list(APP.rglob("*.hpp")))
    jvm_files = sorted(list(APP.rglob("*.kt")) + list(APP.rglob("*.java")))
    for p in qml_files + cpp_files + jvm_files:
        check_balanced(p, p.read_text(encoding="utf-8"))

    # 5. Validate AndroidManifest.xml and styles.xml
    manifest_path = APP / "android/AndroidManifest.xml"
    styles_path = APP / "android/res/values/styles.xml"
    try:
        m_root = ET.parse(manifest_path).getroot()
        ns = "{http://schemas.android.com/apk/res/android}"
        cats_launcher, cats_alias, cats_secondary = set(), set(), set()
        app_el = m_root.find("application")
        if app_el is None:
            errors.append("AndroidManifest.xml missing <application>")
        else:
            for act in app_el.findall("activity"):
                name = act.get(f"{ns}name", "")
                for cat in act.findall("./intent-filter/category"):
                    cn = cat.get(f"{ns}name", "")
                    if name == ".MainActivity":
                        cats_launcher.add(cn)
                    elif name == ".SecondaryDisplayActivity":
                        cats_secondary.add(cn)
            for alias in app_el.findall("activity-alias"):
                name = alias.get(f"{ns}name", "")
                enabled = alias.get(f"{ns}enabled", "")
                if name == ".HomeAlias" and enabled != "false":
                    warnings.append(".HomeAlias should default to android:enabled='false'")
                for cat in alias.findall("./intent-filter/category"):
                    cats_alias.add(cat.get(f"{ns}name", ""))
            notif_svc_ok = False
            for svc in app_el.findall("service"):
                if svc.get(f"{ns}name", "") == ".CaelestiaNotificationListener":
                    if svc.get(f"{ns}permission", "") == "android.permission.BIND_NOTIFICATION_LISTENER_SERVICE":
                        notif_svc_ok = True
            if not notif_svc_ok:
                errors.append("AndroidManifest.xml missing .CaelestiaNotificationListener service with BIND_NOTIFICATION_LISTENER_SERVICE")
        if "android.intent.category.LAUNCHER" not in cats_launcher:
            errors.append("MainActivity missing CATEGORY_LAUNCHER")
        if "android.intent.category.HOME" not in cats_alias:
            errors.append("HomeAlias missing CATEGORY_HOME")
        if "android.intent.category.SECONDARY_HOME" not in cats_secondary:
            errors.append("SecondaryDisplayActivity missing CATEGORY_SECONDARY_HOME")
    except ET.ParseError as exc:
        errors.append(f"AndroidManifest.xml parse error: {exc}")

    try:
        ET.parse(styles_path)
    except ET.ParseError as exc:
        errors.append(f"styles.xml parse error: {exc}")

    # 6. Validate local paths in app/CMakeLists.txt
    cmake_text = (APP / "CMakeLists.txt").read_text(encoding="utf-8")
    cmake_refs = 0
    for m in re.finditer(r"^\s*((?:src|qml|shim)/[A-Za-z0-9_./-]+)\s*$", cmake_text, re.M):
        ref = m.group(1)
        cmake_refs += 1
        if not (APP / ref).exists():
            errors.append(f"CMakeLists.txt references missing path: {ref}")

    # 7. Validate all upstream/caelestia-lib/local file paths in app/cmake/upstream-plugins.cmake
    up_cmake = (APP / "cmake/upstream-plugins.cmake").read_text(encoding="utf-8")
    up_refs = 0
    for m in re.finditer(r'"\$\{(UPSTREAM_DIR|CAELESTIA_LIB_DIR|CMAKE_CURRENT_SOURCE_DIR)\}/([^"]+)"', up_cmake):
        var, rel = m.group(1), m.group(2)
        if var == "UPSTREAM_DIR":
            target = UPSTREAM / rel
        elif var == "CAELESTIA_LIB_DIR":
            target = CAELESTIA_LIB / rel
        else:
            target = APP / rel
        # Skip pure link targets / directories created in CMake? Check existence for all files/dirs
        up_refs += 1
        if not target.exists():
            errors.append(f"upstream-plugins.cmake missing path: ${{{var}}}/{rel}")

    # 8. Validate GitHub Actions workflow YAML
    wf_path = BASE / ".github/workflows/build-android.yml"
    wf_text = wf_path.read_text(encoding="utf-8")
    try:
        import yaml  # type: ignore
        parsed = yaml.safe_load(wf_text)
        if not isinstance(parsed, dict) or "jobs" not in parsed:
            errors.append("build-android.yml missing top-level 'jobs' key")
        yaml_mode = "pyyaml"
    except ImportError:
        if "jobs:" not in wf_text or "steps:" not in wf_text or "matrix:" not in wf_text or "\t" in wf_text:
            errors.append("build-android.yml basic YAML structure check failed")
        yaml_mode = "basic-fallback"

    print(f"QS shims     : {len(expected_qs_modules) - len(missing_qs)}/{len(expected_qs_modules)} modules; {len(audited_symbols) - len(missing_symbols)}/{len(audited_symbols)} audited symbols mapped")
    print(f"Caelestia    : {len(expected_caelestia_shims) - len(missing_cs)}/{len(expected_caelestia_shims)} shim modules; {len(palette_names) - len(missing_palette)}/{len(palette_names)} palette colours (palette + tPalette)")
    print(f"CMake paths  : {cmake_refs} app refs, {up_refs} upstream/lib refs verified")
    print(f"Files checked: {len(qml_files)} QML, {len(cpp_files)} C++/HPP, {len(jvm_files)} JVM")
    print(f"Workflow YAML: {yaml_mode}")
    for w in warnings:
        print(f"WARN: {w}")
    for e in errors:
        print(f"ERROR: {e}")

    if errors:
        print(f"\nFAILED with {len(errors)} error(s).")
        return 1
    print("\nPASSED (0 errors).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
