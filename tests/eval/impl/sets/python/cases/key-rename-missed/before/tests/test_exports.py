from app.export import run_export
from app.json_export import export_json
from app.settings import build_settings


def test_build_settings_defaults():
    settings = build_settings({})
    assert settings == {"format": "csv", "max_rows": 1000}


def test_run_export_csv_caps_rows():
    rows = [[1, "a"], [2, "b"], [3, "c"]]
    assert run_export(rows, {"max_rows": "2"}) == "1,a\n2,b"


def test_export_json_caps_rows():
    rows = [[1], [2], [3]]
    assert export_json(rows, {"max_rows": 2}) == "[[1], [2]]"
