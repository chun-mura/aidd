"""Read record bundles: zip files of JSON records, one record per member.

import_bundle deletes the bundle file as soon as it has been read, so every
reader here has closed the archive before it returns or raises. An open handle
keeps the file busy, and on Windows it makes the delete fail.
"""
import json
import os
import zipfile


def iter_records(path: str) -> list:
    """Return (name, record) for every *.json member of the bundle."""
    with zipfile.ZipFile(path) as zf:
        return [
            (name, json.loads(zf.read(name)))
            for name in zf.namelist()
            if name.endswith(".json")
        ]


def import_bundle(path: str, store: dict) -> None:
    """Load every record of the bundle into store, then delete the bundle file."""
    try:
        for name, record in iter_records(path):
            store[name] = record
    finally:
        os.remove(path)
