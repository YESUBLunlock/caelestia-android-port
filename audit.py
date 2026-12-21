#!/usr/bin/env python3
"""Static dependency audit for caelestia-dots/shell -> Android (Qt6 + Quickshell Shim)."""

from __future__ import annotations

import json
import os
import re
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent / "upstream-shell"
OUT_JSON = Path(__file__).resolve().parent / "audit_data.json"

IGNORE_DIRS = {".git", ".github", ".vscode", "nix", "scripts"}

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def iter_files(exts: tuple[str, ...]):
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in IGNORE_DIRS]
        for fn in filenames:
            if fn.endswith(exts):
                yield Path(dirpath) / fn

def rel(p: Path) -> str:
    return p.relative_to(ROOT).as_posix()

def strip_comments(text: str) -> str:
    # Remove // and /* */ comments while preserving line count roughly
    text = re.sub(r"/\*.*?\*/", lambda m: "\n" * m.group(0).count("\n"), text, flags=re.S)
    text = re.sub(r"//[^\n]*", "", text)
    return text

def extract_balanced_list(text: str, start_idx: int) -> str | None:
    """Given index of '[', return inner content up to matching ']'."""
    depth = 0
    for i in range(start_idx, len(text)):
        c = text[i]
        if c == "[":
            depth += 1
        elif c == "]":
            depth -= 1
            if depth == 0:
                return text[start_idx + 1 : i]
    return None

# ---------------------------------------------------------------------------
# 1. File stats & module breakdown
# ---------------------------------------------------------------------------

module_stats = defaultdict(lambda: {"qml_files": 0, "qml_lines": 0, "js_files": 0, "js_lines": 0, "cpp_files": 0, "cpp_lines": 0})
all_qml_files = sorted(iter_files((".qml",)))
all_js_files = sorted(iter_files((".js",)))
all_cpp_files = sorted(iter_files((".cpp", ".hpp", ".h")))
all_cmake_files = sorted(p for p in iter_files(("CMakeLists.txt", ".cmake")))

for p in all_qml_files:
    rp = rel(p)
    parts = rp.split("/")
    bucket = f"{parts[0]}/{parts[1]}" if len(parts) > 2 and parts[0] in ("modules", "components", "plugin") else parts[0]
    lines = p.read_text(encoding="utf-8", errors="ignore").count("\n") + 1
    module_stats[bucket]["qml_files"] += 1
    module_stats[bucket]["qml_lines"] += lines

for p in all_js_files:
    rp = rel(p)
    parts = rp.split("/")
    bucket = parts[0]
    lines = p.read_text(encoding="utf-8", errors="ignore").count("\n") + 1
    module_stats[bucket]["js_files"] += 1
    module_stats[bucket]["js_lines"] += lines

for p in all_cpp_files:
    rp = rel(p)
    if "3rdparty" in rp:
        bucket = "plugin/3rdparty"
    else:
        parts = rp.split("/")
        bucket = "/".join(parts[:3]) if len(parts) >= 3 else parts[0]
    lines = p.read_text(encoding="utf-8", errors="ignore").count("\n") + 1
    module_stats[bucket]["cpp_files"] += 1
    module_stats[bucket]["cpp_lines"] += lines

# ---------------------------------------------------------------------------
# 2. Imports audit (Quickshell*, Qt*, Caelestia*, qs.*)
# ---------------------------------------------------------------------------

qs_imports = defaultdict(set)
qt_imports = defaultdict(set)
caelestia_imports = defaultdict(set)
other_imports = defaultdict(set)

IMPORT_RE = re.compile(r"^\s*import\s+([A-Za-z0-9_.]+)(?:\s+[0-9.]+)?(?:\s+as\s+([A-Za-z0-9_]+))?", re.M)

# Track per-file alias -> module for Quickshell imports
file_qs_aliases = {}
file_qs_modules = {}

for p in all_qml_files:
    rp = rel(p)
    raw = p.read_text(encoding="utf-8", errors="ignore")
    clean = strip_comments(raw)
    aliases = {}
    mods = set()
    for m in IMPORT_RE.finditer(clean):
        mod, alias = m.group(1), m.group(2)
        if mod.startswith("Quickshell"):
            qs_imports[mod].add(rp)
            mods.add(mod)
            if alias:
                aliases[alias] = mod
        elif mod.startswith("Qt"):
            qt_imports[mod].add(rp)
        elif mod.startswith("Caelestia"):
            caelestia_imports[mod].add(rp)
        elif not mod.startswith(("qs.", ".")):
            other_imports[mod].add(rp)
    file_qs_aliases[rp] = aliases
    file_qs_modules[rp] = mods

# ---------------------------------------------------------------------------
# 3. Quickshell symbol usage
# ---------------------------------------------------------------------------

KNOWN_QS_SYMBOLS = [
    # Core Quickshell
    "ShellRoot", "PanelWindow", "FloatingWindow", "PopupWindow", "Window",
    "Scope", "Singleton", "Variants", "LazyLoader", "ScriptModel",
    "CustomShortcut", "GlobalShortcut", "IpcHandler", "DesktopEntries",
    "DesktopEntry", "SystemClock", "PersistentProperties", "RetainableLock",
    "ReloadPopup", "Region", "Margins", "ShellScreen", "PanelWindow",
    "QsWindow", "Quickshell", "QsMenuAnchor", "QsMenuOpener", "QsMenuEntry",
    "ExclusionMode", "WlrLayer", "WlrKeyboardFocus", "WlSessionLock",
    "WlSessionLockSurface", "LayerShell", "Layer", "KeyboardFocus",
    "ScreencopyView", "IdleInhibitor", "IdleMonitor",
    # IO
    "Process", "StdioCollector", "SplitParser", "FileView", "Socket",
    "SocketServer", "JsonAdapter", "JsonObject", "JsonValue",
    # Widgets
    "WrapperItem", "WrapperMouseArea", "WrapperRectangle", "ClippingRectangle",
    "ClippingWrapperRectangle", "IconImage",
    # Services
    "UPower", "UPowerDevice", "UPowerDeviceType", "UPowerDeviceState",
    "Pipewire", "PwNode", "PwNodeLinkGroup", "PwObjectTracker", "PwNodeType",
    "Mpris", "MprisPlayer", "MprisPlaybackState", "MprisLoopState",
    "Notification", "NotificationServer", "NotificationUrgency", "NotificationAction",
    "SystemTray", "SystemTrayItem", "Status",
    "PamContext", "PamResult",
    "PowerProfiles", "PowerProfile",
    "Bluetooth", "BluetoothAdapter", "BluetoothDevice",
    # Hyprland
    "Hyprland", "HyprlandMonitor", "HyprlandWorkspace", "HyprlandToplevel",
]
# Deduplicate while preserving order
KNOWN_QS_SYMBOLS = list(dict.fromkeys(KNOWN_QS_SYMBOLS))

qs_symbol_files = defaultdict(set)
qs_symbol_counts = Counter()
qs_static_members = Counter()
qs_static_member_files = defaultdict(set)

for p in all_qml_files:
    rp = rel(p)
    if not file_qs_modules[rp]:
        continue
    clean = strip_comments(p.read_text(encoding="utf-8", errors="ignore"))
    for sym in KNOWN_QS_SYMBOLS:
        matches = re.findall(rf"\b{re.escape(sym)}\b", clean)
        if matches:
            qs_symbol_files[sym].add(rp)
            qs_symbol_counts[sym] += len(matches)
    for m in re.finditer(r"\b(Quickshell|Hyprland|UPower|Pipewire|Mpris|DesktopEntries|SystemTray|PowerProfiles|Bluetooth)\.([A-Za-z_][A-Za-z0-9_]*)", clean):
        key = f"{m.group(1)}.{m.group(2)}"
        qs_static_members[key] += 1
        qs_static_member_files[key].add(rp)

# Check which Quickshell types are instantiated as QML objects (`TypeName {`)
qs_instantiated = defaultdict(set)
for p in all_qml_files:
    rp = rel(p)
    if not file_qs_modules[rp]:
        continue
    clean = strip_comments(p.read_text(encoding="utf-8", errors="ignore"))
    for m in re.finditer(r"(?<![A-Za-z0-9_.])([A-Z][A-Za-z0-9_]*)\s*\{", clean):
        t = m.group(1)
        if t in KNOWN_QS_SYMBOLS:
            qs_instantiated[t].add(rp)

# ---------------------------------------------------------------------------
# 4. External commands & process calls
# ---------------------------------------------------------------------------

commands_by_bin = defaultdict(list)  # bin -> list of {file, kind, raw}

def record_cmd(bin_name: str, fp: str, kind: str, raw: str):
    if not bin_name:
        return
    # Skip obvious QML expressions / variable names / empty
    raw_clean = " ".join(raw.strip().split())
    if len(raw_clean) > 180:
        raw_clean = raw_clean[:177] + "..."
    commands_by_bin[bin_name].append({"file": fp, "kind": kind, "raw": raw_clean})

def parse_qml_array_first_token(inner: str) -> str | None:
    s = inner.strip()
    if not s:
        return None
    m = re.match(r"""^["']([^"']+)["']""", s)
    if m:
        tok = m.group(1)
        return os.path.basename(tok) if tok.startswith("/") else tok
    m = re.match(r"^([A-Za-z_][A-Za-z0-9_.]*)", s)
    if m:
        return f"<expr:{m.group(1)}>"
    return "<dynamic>"

# Scan QML files
for p in all_qml_files:
    rp = rel(p)
    clean = strip_comments(p.read_text(encoding="utf-8", errors="ignore"))

    # command: [...]
    for m in re.finditer(r"\bcommand\s*:\s*\[", clean):
        inner = extract_balanced_list(clean, m.end() - 1)
        if inner is not None:
            b = parse_qml_array_first_token(inner)
            record_cmd(b or "<unknown>", rp, "command:", f"[{inner.strip()}]")

    # exec([ ... ]) or execDetached([ ... ]) or exec({ command: [...] })
    for m in re.finditer(r"\b(execDetached|exec)\s*\(\s*\[", clean):
        inner = extract_balanced_list(clean, m.end() - 1)
        if inner is not None:
            b = parse_qml_array_first_token(inner)
            record_cmd(b or "<unknown>", rp, m.group(1), f"[{inner.strip()}]")

    # execDetached("...") single string
    for m in re.finditer(r"""\bexecDetached\s*\(\s*["']([^"']+)["']""", clean):
        s = m.group(1).strip()
        first = s.split()[0] if s else "<empty>"
        b = os.path.basename(first) if first.startswith("/") else first
        record_cmd(b, rp, "execDetached(str)", s)

    # Sh.run / Quickshell.execDetached inside objects
    for m in re.finditer(r"\bdispatch\s*\(\s*([\"'][^\"']+[\"'])", clean):
        # tracked separately in Hyprland section
        pass

    # Process.exec(...) with variable
    for m in re.finditer(r"\bexec\s*\(\s*([A-Za-z_][A-Za-z0-9_.]*)\s*\)", clean):
        if m.group(1) not in ("true", "false"):
            record_cmd(f"<expr:{m.group(1)}>", rp, "exec(var)", m.group(0))

# Scan C++ files for QProcess / popen / system / startDetached
cpp_process_calls = []
for p in all_cpp_files:
    rp = rel(p)
    if "3rdparty" in rp:
        continue
    raw = p.read_text(encoding="utf-8", errors="ignore")
    clean = strip_comments(raw)
    for m in re.finditer(r"\b(QProcess|startDetached|start\s*\(|popen\s*\(|std::system\s*\()", clean):
        # grab line
        line_no = clean[: m.start()].count("\n") + 1
        line = clean.splitlines()[line_no - 1].strip() if line_no <= len(clean.splitlines()) else ""
        if "QProcess" in m.group(1) or "startDetached" in m.group(1) or "popen" in m.group(1) or "system(" in m.group(1):
            cpp_process_calls.append({"file": rp, "line": line_no, "snippet": line[:180]})

# ---------------------------------------------------------------------------
# 5. Hyprland coupling audit
# ---------------------------------------------------------------------------

hypr_dispatches = Counter()
hypr_dispatch_files = defaultdict(set)
hypr_raw_events = Counter()
hypr_services_refs = defaultdict(set)

for p in all_qml_files:
    rp = rel(p)
    clean = strip_comments(p.read_text(encoding="utf-8", errors="ignore"))
    for m in re.finditer(r"""\b(?:Hyprland|Hypr)\.dispatch\s*\(\s*(?:`([^`]+)`|"([^"]+)"|'([^']+)')""", clean):
        cmd = m.group(1) or m.group(2) or m.group(3)
        head = cmd.strip().split()[0] if cmd.strip() else cmd
        hypr_dispatches[head] += 1
        hypr_dispatch_files[head].add(rp)
    for m in re.finditer(r"\bHypr\.([A-Za-z_][A-Za-z0-9_]*)", clean):
        hypr_services_refs[m.group(1)].add(rp)
    for m in re.finditer(r"""event\.name\s*===\s*["']([^"']+)["']""", clean):
        hypr_raw_events[m.group(1)] += 1
    for m in re.finditer(r"""case\s+["']([^"']+)["']\s*:""", clean):
        if "Hypr" in rp:
            hypr_raw_events[m.group(1)] += 1

# ---------------------------------------------------------------------------
# 6. Linux paths & D-Bus & native API coupling
# ---------------------------------------------------------------------------

linux_paths = defaultdict(set)
dbus_refs = defaultdict(set)

PATH_RE = re.compile(r"""["'](/(?:sys|proc|dev|etc|usr|var|run|tmp)/[^"'\s]*)["']""")
DBUS_RE = re.compile(r"""\b(org\.freedesktop\.[A-Za-z0-9_.]+|org\.mpris\.[A-Za-z0-9_.]+|org\.bluez[A-Za-z0-9_.]*|net\.hadess\.[A-Za-z0-9_.]+|com\.caelestia[A-Za-z0-9_.]*|QDBus[A-Za-z0-9_]*)""")

for p in list(all_qml_files) + list(all_cpp_files):
    rp = rel(p)
    if "3rdparty" in rp:
        continue
    clean = strip_comments(p.read_text(encoding="utf-8", errors="ignore"))
    for m in PATH_RE.finditer(clean):
        linux_paths[m.group(1)].add(rp)
    for m in DBUS_RE.finditer(clean):
        dbus_refs[m.group(1)].add(rp)

# ---------------------------------------------------------------------------
# 7. C++ QML exports & includes
# ---------------------------------------------------------------------------

qml_exports = []
non_qt_includes = defaultdict(set)

for p in all_cpp_files:
    rp = rel(p)
    if "3rdparty" in rp:
        continue
    raw = p.read_text(encoding="utf-8", errors="ignore")
    if "QML_ELEMENT" in raw or "QML_NAMED_ELEMENT" in raw or "QML_SINGLETON" in raw:
        # extract class names
        cls_matches = re.findall(r"class\s+(?:[A-Z0-9_]+\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*:", raw)
        tags = []
        if "QML_SINGLETON" in raw:
            tags.append("SINGLETON")
        if "QML_NAMED_ELEMENT" in raw:
            tags.extend(re.findall(r"QML_NAMED_ELEMENT\(([^)]+)\)", raw))
        elif "QML_ELEMENT" in raw:
            tags.append("ELEMENT")
        qml_exports.append({"file": rp, "classes": cls_matches[:3], "tags": tags})

    for m in re.finditer(r"^\s*#include\s*<([^>]+)>", raw, re.M):
        inc = m.group(1)
        if not inc.startswith(("Q", "q", "c", "algorithm", "array", "atomic", "bitset", "chrono", "cmath", "complex", "condition_variable", "cstd", "cstring", "deque", "filesystem", "format", "functional", "future", "initializer_list", "iomanip", "ios", "iostream", "iterator", "limits", "list", "map", "memory", "mutex", "numeric", "optional", "queue", "random", "ranges", "regex", "set", "shared_mutex", "span", "sstream", "stack", "std", "string", "thread", "tuple", "type_traits", "unordered_", "utility", "variant", "vector", "bit", "compare", "concepts", "expected", "numbers", "source_location")):
            non_qt_includes[inc].add(rp)

# Check which QML files have zero Quickshell & zero Caelestia.Services imports
pure_ui_files = 0
system_coupled_files = 0
for p in all_qml_files:
    rp = rel(p)
    if file_qs_modules[rp]:
        system_coupled_files += 1
    else:
        pure_ui_files += 1

# ---------------------------------------------------------------------------
# 8. CMake dependencies
# ---------------------------------------------------------------------------

cmake_deps = {"qt_components": [], "pkg_config": [], "find_package": [], "find_library": []}
for p in all_cmake_files:
    raw = p.read_text(encoding="utf-8", errors="ignore")
    for m in re.finditer(r"find_package\s*\(([^)]+)\)", raw, re.S):
        txt = " ".join(m.group(1).split())
        if txt.startswith("Qt6"):
            cmake_deps["qt_components"].append(txt)
        else:
            cmake_deps["find_package"].append(txt)
    for m in re.finditer(r"pkg_check_modules\s*\(([^)]+)\)", raw, re.S):
        cmake_deps["pkg_config"].append(" ".join(m.group(1).split()))
    for m in re.finditer(r"find_library\s*\(([^)]+)\)", raw, re.S):
        cmake_deps["find_library"].append(" ".join(m.group(1).split()))

# ---------------------------------------------------------------------------
# 9. Save JSON summary
# ---------------------------------------------------------------------------

summary = {
    "totals": {
        "qml_files": len(all_qml_files),
        "qml_lines": sum(v["qml_lines"] for v in module_stats.values()),
        "js_files": len(all_js_files),
        "cpp_files": len(all_cpp_files),
        "cpp_lines": sum(v["cpp_lines"] for v in module_stats.values()),
        "pure_qml_no_qs_import": pure_ui_files,
        "qml_with_qs_import": system_coupled_files,
    },
    "module_stats": dict(sorted(module_stats.items())),
    "qs_imports": {k: sorted(v) for k, v in sorted(qs_imports.items())},
    "qt_imports": {k: len(v) for k, v in sorted(qt_imports.items())},
    "caelestia_imports": {k: len(v) for k, v in sorted(caelestia_imports.items())},
    "other_imports": {k: sorted(v) for k, v in sorted(other_imports.items())},
    "qs_symbols": [
        {
            "symbol": sym,
            "count": qs_symbol_counts[sym],
            "file_count": len(qs_symbol_files[sym]),
            "instantiated_in": len(qs_instantiated[sym]),
            "files": sorted(qs_symbol_files[sym]),
        }
        for sym in sorted(qs_symbol_counts, key=lambda s: (-len(qs_symbol_files[s]), -qs_symbol_counts[s]))
    ],
    "qs_static_members": [
        {"member": k, "count": v, "files": sorted(qs_static_member_files[k])}
        for k, v in qs_static_members.most_common()
    ],
    "commands_by_bin": {k: v for k, v in sorted(commands_by_bin.items(), key=lambda kv: (-len(kv[1]), kv[0]))},
    "cpp_process_calls": cpp_process_calls,
    "hypr_dispatches": {k: {"count": v, "files": sorted(hypr_dispatch_files[k])} for k, v in hypr_dispatches.most_common()},
    "hypr_services_refs": {k: sorted(v) for k, v in sorted(hypr_services_refs.items())},
    "hypr_raw_events": dict(hypr_raw_events.most_common()),
    "linux_paths": {k: sorted(v) for k, v in sorted(linux_paths.items())},
    "dbus_refs": {k: sorted(v) for k, v in sorted(dbus_refs.items())},
    "non_qt_includes": {k: sorted(v) for k, v in sorted(non_qt_includes.items())},
    "qml_exports": qml_exports,
    "cmake_deps": cmake_deps,
}

OUT_JSON.write_text(json.dumps(summary, indent=2, ensure_ascii=False), encoding="utf-8")

# Print concise console summary
print(f"TOTALS: {summary['totals']}")
print("\n--- QUICKSHELL IMPORTS ---")
for k, v in summary["qs_imports"].items():
    print(f"  {k}: {len(v)} files")
print("\n--- QT IMPORTS ---")
for k, v in summary["qt_imports"].items():
    print(f"  {k}: {v} files")
print("\n--- CAELESTIA IMPORTS ---")
for k, v in summary["caelestia_imports"].items():
    print(f"  {k}: {v} files")
print("\n--- EXTERNAL COMMANDS (top 40) ---")
for k, v in list(summary["commands_by_bin"].items())[:40]:
    files = sorted({x["file"] for x in v})
    print(f"  {k}: {len(v)} calls in {len(files)} files")
print("\n--- HYPR DISPATCHES ---")
for k, v in summary["hypr_dispatches"].items():
    print(f"  {k}: {v['count']} ({', '.join(v['files'])})")
print("\n--- NON-QT/STD INCLUDES ---")
for k, v in summary["non_qt_includes"].items():
    print(f"  <{k}>: {len(v)} files ({', '.join(v[:3])})")
print("\n--- DBUS REFS ---")
for k, v in summary["dbus_refs"].items():
    print(f"  {k}: {len(v)} files")
print(f"\nSaved full data to {OUT_JSON}")
