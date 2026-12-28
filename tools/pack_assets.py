#!/usr/bin/env python3
"""Packs assets/trainer and assets/l10n into compact XZ archives for smaller AAB/APK size.

Source directories (assets/trainer, assets/l10n) are left untouched as the
editable source of truth. Generated archives are written to:
  - assets/trainer_packs/index.json
  - assets/trainer_packs/pack_XX.xz
  - assets/l10n_pack/l10n.xz

Binary entry format inside each .xz payload (little-endian):
  [uint32 name_len][utf8 name][uint32 data_len][raw bytes] ...
"""
from __future__ import annotations

import gzip
import json
import lzma
import os
import struct
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TRAINER_DIR = ROOT / "assets" / "trainer"
TRAINER_OUT = ROOT / "assets" / "trainer_packs"
L10N_DIR = ROOT / "assets" / "l10n"
L10N_OUT = ROOT / "assets" / "l10n_pack"

CHUNK_EXERCISES = 8


def read_maybe_gzip(path: Path) -> bytes:
    raw = path.read_bytes()
    if len(raw) >= 2 and raw[0] == 0x1F and raw[1] == 0x8B:
        return gzip.decompress(raw)
    return raw


def encode_pack(entries: list[tuple[str, bytes]]) -> bytes:
    parts: list[bytes] = []
    for name, data in entries:
        nb = name.encode("utf-8")
        parts.append(struct.pack("<I", len(nb)))
        parts.append(nb)
        parts.append(struct.pack("<I", len(data)))
        parts.append(data)
    return b"".join(parts)


def pack_trainer() -> None:
    if TRAINER_OUT.exists():
        for f in TRAINER_OUT.iterdir():
            if f.is_file():
                f.unlink()
    TRAINER_OUT.mkdir(parents=True, exist_ok=True)

    by_exercise: dict[str, list[tuple[str, bytes]]] = defaultdict(list)
    orig_total = 0

    for gender in ("female", "male"):
        for view in ("front", "side"):
            d = TRAINER_DIR / gender / view
            if not d.exists():
                continue
            for p in sorted(d.glob("*.json")):
                orig_total += p.stat().st_size
                key = f"{gender}/{view}/{p.stem}"
                by_exercise[p.stem].append((key, read_maybe_gzip(p)))

    exercise_names = sorted(by_exercise.keys())
    index: dict[str, int] = {}
    out_total = 0
    pack_count = 0

    for i in range(0, len(exercise_names), CHUNK_EXERCISES):
        chunk_idx = pack_count
        pack_count += 1
        entries: list[tuple[str, bytes]] = []
        for ex in exercise_names[i : i + CHUNK_EXERCISES]:
            index[ex] = chunk_idx
            entries.extend(by_exercise[ex])
        raw_blob = encode_pack(entries)
        compressed = lzma.compress(raw_blob, format=lzma.FORMAT_XZ, preset=6)
        out_path = TRAINER_OUT / f"pack_{chunk_idx:02d}.xz"
        out_path.write_bytes(compressed)
        out_total += len(compressed)

    index_path = TRAINER_OUT / "index.json"
    index_bytes = json.dumps(index, separators=(",", ":")).encode("utf-8")
    index_path.write_bytes(index_bytes)
    out_total += len(index_bytes)

    print(
        f"Trainer: {len(exercise_names)} exercises in {pack_count} packs | "
        f"{orig_total / 1e6:.2f} MB -> {out_total / 1e6:.2f} MB "
        f"(saved {(orig_total - out_total) / 1e6:.2f} MB)"
    )


def pack_l10n() -> None:
    if L10N_OUT.exists():
        for f in L10N_OUT.iterdir():
            if f.is_file():
                f.unlink()
    L10N_OUT.mkdir(parents=True, exist_ok=True)

    entries: list[tuple[str, bytes]] = []
    orig_total = 0
    for p in sorted(L10N_DIR.glob("*.json")):
        orig_total += p.stat().st_size
        entries.append((p.stem, read_maybe_gzip(p)))

    raw_blob = encode_pack(entries)
    compressed = lzma.compress(raw_blob, format=lzma.FORMAT_XZ, preset=6)
    out_path = L10N_OUT / "l10n.xz"
    out_path.write_bytes(compressed)

    print(
        f"L10n: {len(entries)} files | "
        f"{orig_total / 1e6:.2f} MB -> {len(compressed) / 1e6:.2f} MB "
        f"(saved {(orig_total - len(compressed)) / 1e6:.2f} MB)"
    )


if __name__ == "__main__":
    pack_trainer()
    pack_l10n()
