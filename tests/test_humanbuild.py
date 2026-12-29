#!/usr/bin/env python3
"""Skeleton tests: manifest shape and mounting-pipe generation. No bob needed."""
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(ROOT))
import humanbuild


def main():
    manifest = json.loads((ROOT / "plugin.json").read_text(encoding="utf-8"))
    assert manifest["name"] == "humanbuild"
    assert manifest["host"]["engine_changes"] == "none"
    assert {t["name"] for t in manifest["mcp_tools"]} == {
        "human_spec", "human_build", "human_doctor"}
    pipe = humanbuild.mounting_pipe({"height": 1.8, "age": 30})
    for needle in ('skeleton("biped", 1.8)', 'load("human_body.obj")',
                   'bind(p)', 'bind(p, "head")', 'mat("skin"'):
        assert needle in pipe, needle
    assert humanbuild.doctor() in (0, 1)  # bob may be absent; report still prints
    print("humanbuild skeleton tests ok")


if __name__ == "__main__":
    main()
