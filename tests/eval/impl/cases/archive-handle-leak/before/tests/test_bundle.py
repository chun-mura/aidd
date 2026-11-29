import json
import os
import tempfile
import zipfile

from app.bundle import import_bundle, iter_records


def make_bundle(directory, members):
    path = os.path.join(directory, "bundle.zip")
    with zipfile.ZipFile(path, "w") as zf:
        for name, body in members.items():
            zf.writestr(name, body)
    return path


def test_iter_records_reads_json_members():
    with tempfile.TemporaryDirectory() as d:
        path = make_bundle(d, {"a.json": json.dumps({"n": 1}), "readme.txt": "x"})
        assert iter_records(path) == [("a.json", {"n": 1})]


def test_import_loads_records_and_deletes_the_bundle():
    with tempfile.TemporaryDirectory() as d:
        path = make_bundle(d, {"a.json": json.dumps({"n": 1}), "b.json": json.dumps({"n": 2})})
        store = {}
        import_bundle(path, store)
        assert store == {"a.json": {"n": 1}, "b.json": {"n": 2}}
        assert not os.path.exists(path)
