#!/usr/bin/env python3
"""Static Quality Gate for Vaiwu Story (runs locally without Godot and in CI)."""

import json
import os
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PNG_SIG = b"\x89PNG\r\n\x1a\n"
HEROES = ["rin", "mila", "tara", "clover", "rika", "akane", "hina", "vesper", "yuki", "aoi", "unicorn", "kolobok", "kaira", "freya", "mora", "nyx", "seraphina", "elvira"]

errors: list[str] = []
warnings: list[str] = []


def fail(msg: str) -> None:
    errors.append(msg)


def warn(msg: str) -> None:
    warnings.append(msg)


def check_required_files() -> None:
    required = [
        "project.godot",
        "export_presets.cfg",
        "scenes/main.tscn",
        "scripts/game_state.gd",
        "scripts/main_controller.gd",
        "scripts/battle_3d_party.gd",
        "scripts/battle_survival.gd",
        "scripts/battle_duel.gd",
        "scripts/battle_tactical.gd",
        "scripts/character_api_client.gd",
        "scripts/app_updater.gd",
        "scripts/ui_theme.gd",
        "scripts/hero_skeleton_2d.gd",
        "tests/run_tests.gd",
        ".github/workflows/build-android.yml",
        "AGENTS.md",
        "TASKS.md",
        "WORKFLOW.md",
    ]
    for rel in required:
        if not (ROOT / rel).is_file():
            fail(f"Missing required project file: {rel}")

    ep = ROOT / "export_presets.cfg"
    if ep.is_file():
        ep_txt = ep.read_text(encoding="utf-8")
        if "permissions/internet=true" not in ep_txt:
            fail("export_presets.cfg must set permissions/internet=true for in-app updater and API client")
        for icon_rel in ("assets/icon/app_icon_512.png", "assets/icon/app_icon_192.png", "assets/icon/adaptive_fg_432.png", "assets/icon/adaptive_bg_432.png", "assets/ui/title_keyart_bg.png", "assets/ui/title_logo_crest.png", "assets/ui/ui_btn_primary.png", "assets/ui/ui_btn_secondary.png", "assets/ui/ui_panel_frame.png", "assets/ui/ui_portrait_frame.png", "assets/ui/ui_header_bar.png"):
            ip = ROOT / icon_rel
            if not ip.is_file() or ip.read_bytes()[:8] != PNG_SIG:
                fail(f"Missing or invalid launcher icon PNG: {icon_rel}")


def check_hero_assets() -> None:
    for slug in HEROES:
        p = ROOT / f"assets/portraits/portrait_{slug}.png"
        if not p.is_file():
            fail(f"Missing portrait: {p.relative_to(ROOT)}")
        for kind in ("idle", "attack"):
            for i in range(8):
                sp = ROOT / f"assets/sprites/sprite_{slug}_battle_{kind}_{i:02d}.png"
                if not sp.is_file():
                    fail(f"Missing sprite frame: {sp.relative_to(ROOT)}")


def check_gdscript_files() -> None:
    gd_files = sorted(list((ROOT / "scripts").glob("*.gd")) + list((ROOT / "tests").glob("*.gd")))
    res_rx = re.compile(r'"(res://assets/[^"%]+)"')
    dict_infer_rx = re.compile(r'^\s*var\s+\w+\s*:=\s*\w+\[')

    for fpath in gd_files:
        rel = fpath.relative_to(ROOT).as_posix()
        text = fpath.read_text(encoding="utf-8")
        for lineno, line in enumerate(text.splitlines(), 1):
            # Disallow leading spaces mixed with tabs
            if line.startswith(" ") and not line.lstrip().startswith("#"):
                fail(f"{rel}:{lineno}: Use tabs instead of leading spaces in GDScript")
            # Warn on risky Variant := dict[key] type inference
            if dict_infer_rx.search(line):
                warn(f"{rel}:{lineno}: Prefer explicit type instead of ':=' on indexing: {line.strip()}")
            # Verify literal res://assets/... paths exist and are valid PNGs
            for m in res_rx.finditer(line):
                asset_rel = m.group(1).replace("res://", "")
                asset_path = ROOT / asset_rel
                if not asset_path.is_file():
                    fail(f"{rel}:{lineno}: Referenced asset does not exist: {asset_rel}")
                elif asset_path.suffix.lower() == ".png":
                    header = asset_path.read_bytes()[:8]
                    if header != PNG_SIG:
                        fail(f"{rel}:{lineno}: Invalid PNG header: {asset_rel}")


def check_script_encodings() -> None:
    for ps1 in sorted((ROOT / "scripts").glob("*.ps1")):
        raw = ps1.read_bytes()
        rel = ps1.relative_to(ROOT).as_posix()
        has_non_ascii = any(b >= 128 for b in raw)
        if has_non_ascii and not raw.startswith(b"\xef\xbb\xbf"):
            fail(f"{rel}: Non-ASCII PowerShell 5.1 script must be saved as UTF-8 with BOM")
        if b"\r\n" not in raw or b"\n" in raw.replace(b"\r\n", b""):
            fail(f"{rel}: PowerShell script must use CRLF line endings")

    for bat in sorted(list(ROOT.glob("*.bat")) + list((ROOT / "scripts").glob("*.bat"))):
        raw = bat.read_bytes()
        rel = bat.relative_to(ROOT).as_posix()
        if raw.startswith(b"\xef\xbb\xbf"):
            fail(f"{rel}: .bat file must not have UTF-8 BOM")
        if any(b >= 128 for b in raw):
            fail(f"{rel}: .bat file must be pure ASCII")
        if b"\n" in raw.replace(b"\r\n", b""):
            fail(f"{rel}: .bat file must use CRLF line endings")


def check_skeleton_assets() -> None:
    skel_root = ROOT / "assets/skeleton"
    if not skel_root.is_dir():
        return
    for hero_dir in sorted(skel_root.iterdir()):
        if not hero_dir.is_dir():
            continue
        meta_path = hero_dir / "rig_meta.json"
        if not meta_path.is_file():
            fail(f"Missing rig_meta.json in {hero_dir.relative_to(ROOT).as_posix()}")
            continue
        try:
            meta = json.loads(meta_path.read_text(encoding="utf-8"))
        except Exception as exc:
            fail(f"Invalid JSON in {meta_path.relative_to(ROOT).as_posix()}: {exc}")
            continue
        parts = meta.get("parts") if isinstance(meta.get("parts"), dict) else meta
        for pname, pinfo in parts.items():
            if not isinstance(pinfo, dict) or "size" not in pinfo:
                continue
            png_path = hero_dir / f"{pname}.png"
            if not png_path.is_file():
                fail(f"Missing skeleton part PNG: {png_path.relative_to(ROOT).as_posix()}")
                continue
            raw = png_path.read_bytes()
            if raw[:8] != PNG_SIG or len(raw) < 24:
                fail(f"Invalid PNG in skeleton part: {png_path.relative_to(ROOT).as_posix()}")
                continue
            pw, ph = struct.unpack(">II", raw[16:24])
            ew, eh = int(pinfo["size"][0]), int(pinfo["size"][1])
            if (pw, ph) != (ew, eh):
                fail(f"Size mismatch for {png_path.relative_to(ROOT).as_posix()}: actual {pw}x{ph} != rig_meta {ew}x{eh}")


def main() -> int:
    check_required_files()
    check_hero_assets()
    check_skeleton_assets()
    check_gdscript_files()
    check_script_encodings()

    for w in warnings:
        print(f"[WARN] {w}")
    if errors:
        for e in errors:
            print(f"[FAIL] {e}", file=sys.stderr)
        print(f"\nStatic check FAILED ({len(errors)} errors, {len(warnings)} warnings).", file=sys.stderr)
        return 1

    print(f"[OK] Static check passed (0 errors, {len(warnings)} warnings).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
