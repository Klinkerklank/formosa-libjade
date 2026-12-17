#!/usr/bin/env python3
"""Merge the reports of a proof-checking run that has one job per scenario.

    timing-merge-reports.py DIR REPORT MEMORY

DIR has one directory proofs-report-NAME for every scenario NAME of
proofs/tests.config (its sections [test-NAME]), with what the job of the
scenario produced: proofs/timing.yml, the report of `easycrypt runtest
-report`, and proofs-maxrss.jsonl, the log of scripts/ecmem.

Writes REPORT, the nodes of these reports in the order of the scenarios (a
report of all the scenarios, as a single runtest invocation writes it), and
MEMORY, the lines of these logs. They are the inputs of
scripts/timing-report-to-json.py.

Exits non-zero if a scenario has no report or an empty one.
"""

import configparser
import sys
from pathlib import Path

import yaml

REPO = Path(__file__).resolve().parent.parent


def scenarios():
    config = configparser.ConfigParser()
    config.read(REPO / "proofs" / "tests.config")
    return [s.removeprefix("test-") for s in config.sections() if s.startswith("test-")]


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    src, report, memory = map(Path, sys.argv[1:])

    nodes, lines, missing = [], [], []
    for name in scenarios():
        job = src / f"proofs-report-{name}"
        try:
            part = yaml.safe_load((job / "proofs" / "timing.yml").read_text())
        except OSError:
            part = None
        if not part:
            missing.append(name)
            continue
        nodes.extend(part)
        log = job / "proofs-maxrss.jsonl"
        if log.is_file():
            lines.extend(l for l in log.read_text().splitlines() if l.strip())

    if missing:
        sys.exit(f"{src}: no report for the scenario(s) {' '.join(missing)}")

    report.write_text(yaml.safe_dump(nodes, default_flow_style=None, sort_keys=False))
    memory.write_text("".join(l + "\n" for l in lines))
    files = sum(len(n.get("details", [])) for n in nodes)
    print(f"{report}: {files} files in {len(nodes)} directories; "
          f"{memory}: {len(lines)} lines")


if __name__ == "__main__":
    main()
