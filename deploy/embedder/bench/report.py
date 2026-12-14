"""Writes one option's results as a table, with the pass rule Benny was given on 2026-12-13.

    report.py result.json <memory now, as Docker prints it> <peak bytes or ""> <image bytes or ""> <seconds to start> <yes|no> <cap in MB>

The rule: an option passes with at least 40 of the 45 reworded requests found, under 300 MB of memory in use,
under 50 ms for one text, and surviving a start inside the 300 MB cap. If both options pass, option 2 (the
ready-made container) is the pick, because it is less of our own code to keep up.
"""
import json
import sys

NEED_FOUND, NEED_MB, NEED_MS, NEED_NUMBERS = 40, 300, 50, 768


def docker_mb(text: str):
    """'93.5MiB' -> 98.0 (MB). None when Docker printed something else."""
    for unit, factor in (("GiB", 1024 * 1024 * 1024), ("MiB", 1024 * 1024), ("KiB", 1024), ("B", 1)):
        if text.endswith(unit):
            try:
                return float(text[: -len(unit)]) * factor / 1e6
            except ValueError:
                return None
    return None


def main() -> int:
    r = json.load(open(sys.argv[1]))
    now_mb = docker_mb(sys.argv[2])
    peak_mb = int(sys.argv[3]) / 1e6 if sys.argv[3].strip().isdigit() else None
    image_mb = int(sys.argv[4]) / 1e6 if sys.argv[4].strip().isdigit() else None
    start_s, capped, cap_mb = sys.argv[5], sys.argv[6], sys.argv[7]

    checks = [
        ("finds the right listing", r["reworded_found"] >= NEED_FOUND),
        ("memory", now_mb is not None and now_mb < NEED_MB),
        ("speed", r["ms_median"] < NEED_MS),
        ("runs inside the cap", capped == "yes"),
    ]
    failed = [name for name, ok in checks if not ok]

    def mb(v):
        return "not read" if v is None else f"{v:.0f} MB"

    rows = [
        ("Reworded requests with a right listing in the top five",
         f'{r["reworded_found"]} of {r["reworded_total"]}', f"{NEED_FOUND} or more"),
        ("Same-word requests", f'{r["same_words_found"]} of {r["same_words_total"]}', ""),
        ("Misspelled requests", f'{r["typos_found"]} of {r["typos_total"]}', ""),
        ("Time for one text, middle value", f'{r["ms_median"]} ms', f"under {NEED_MS} ms"),
        ("Time for one text, slowest in twenty", f'{r["ms_slowest_in_20"]} ms', ""),
        ("Memory in use after the test", mb(now_mb), f"under {NEED_MB} MB"),
        ("Highest memory during the test, file cache included", mb(peak_mb), ""),
        (f"Starts and answers inside a {cap_mb} MB cap", capped, "yes"),
        ("Numbers in each vector", str(r["numbers_per_vector"]), f"{NEED_NUMBERS} (the side table's size)"),
        ("Seconds from start to first answer", start_s, ""),
        ("Size of the image on disk", mb(image_mb), ""),
    ]
    out = [f'### {r["label"]}', "", "| What was measured | Result | Needed to pass |", "|---|---|---|"]
    out += [f"| {a} | {b} | {c} |" for a, b, c in rows]
    out.append("")
    if failed:
        out.append("**Does not pass:** " + ", ".join(failed) + ".")
    else:
        out.append("**Passes all four checks.**")
    if r["numbers_per_vector"] != NEED_NUMBERS:
        out.append("")
        out.append(f'Note: its vectors hold {r["numbers_per_vector"]} numbers, not {NEED_NUMBERS}. '
                   "The model's last layer was probably not applied.")
    if r.get("reworded_missed"):
        out.append("")
        out.append("Reworded requests it missed: " + "; ".join(r["reworded_missed"]) + ".")
    out.append("")
    out.append("GitHub's ARM machine is faster than LCM's. Read the milliseconds as a best case.")
    out.append("")
    print("\n".join(out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
