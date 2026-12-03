#!/usr/bin/env python3
"""Read-only inventory of exact embedded image duplicates; never modifies assets."""
import argparse
import hashlib
import json
import struct
from pathlib import Path

def inventory(path):
    with path.open("rb") as f:
        header = f.read(12)
        if len(header) != 12:
            raise ValueError("short header")
        magic, version, total = struct.unpack("<4sII", header)
        if (magic, version, total) != (b"glTF", 2, path.stat().st_size):
            raise ValueError("invalid GLB header")
        size, kind = struct.unpack("<I4s", f.read(8))
        if kind != b"JSON" or size > total - 20:
            raise ValueError("invalid JSON chunk")
        doc = json.loads(f.read(size))
        chunk = f.read(8)
        if not chunk:
            return []
        length, kind = struct.unpack("<I4s", chunk)
        start = f.tell()
        if kind != b"BIN\x00" or start + length > total:
            raise ValueError("invalid BIN chunk")
        result = []
        for i, image in enumerate(doc.get("images", [])):
            if "bufferView" not in image:
                continue
            view = doc["bufferViews"][image["bufferView"]]
            offset, count = view.get("byteOffset", 0), view["byteLength"]
            if view["buffer"] != 0 or offset < 0 or count <= 0 or offset + count > length:
                raise ValueError("invalid image buffer view")
            f.seek(start + offset)
            digest = hashlib.sha256()
            remaining = count
            while remaining:
                data = f.read(min(remaining, 1024 * 1024))
                if not data:
                    raise ValueError("truncated image")
                digest.update(data)
                remaining -= len(data)
            result.append((digest.hexdigest(), count, i))
        return result

def audit(root):
    groups, errors = {}, []
    for path in sorted(root.rglob("*.glb")):
        if path.is_symlink() or not path.resolve().is_relative_to(root.resolve()):
            continue
        try:
            for digest, count, index in inventory(path):
                groups.setdefault(digest, []).append({
                    "file": str(path.relative_to(root)), "image": index, "bytes": count})
        except (OSError, ValueError, KeyError, IndexError, TypeError, struct.error) as exc:
            errors.append({"file": str(path.relative_to(root)), "error": str(exc)})
    duplicates = [{"sha256": digest, "occurrences": items,
                   "duplicate_payload_bytes": items[0]["bytes"] * (len(items)-1)}
                  for digest, items in sorted(groups.items())
                  if len({item["file"] for item in items}) > 1]
    return {"duplicates": duplicates, "errors": errors,
            "note": "Exact embedded image bytes only; not a material compatibility or release savings estimate. No asset changes."}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    args = parser.parse_args()
    if not args.root.is_dir():
        parser.error("root must be an existing directory")
    report = audit(args.root)
    print(json.dumps(report, indent=2))
    return int(bool(report["errors"]))

if __name__ == "__main__":
    raise SystemExit(main())
