"""Build every lab's architecture/ folder from one data file per lab (docs/report/data/t1_0N.py).

Writes, per lab:
  architecture/solution-report.html  interactive diagram (paths, acts, play the request, break it, click a service)
  architecture/diagram.md            the text view, linking to the interactive report
  architecture/solution-report.md    the full write-up
  architecture/adr-001-<slug>.md     the one design decision that matters most
  architecture/threat-notes.md       threats, the control that answers each, what's left

Run from the repo root:  python docs/report/build_reports.py
"""
import importlib.util, json, pathlib, html

ROOT = pathlib.Path(__file__).resolve().parents[2]
PAGES = "https://jkayodeabusi.github.io/gcp-solutions-labs"


def load(p):
    spec = importlib.util.spec_from_file_location(p.stem, p)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m.LAB


def readme_services(folder):
    """The services table (section 3) of the lab's README: [service, job, stops, hands to, setting]."""
    txt = (ROOT / "track1-networking-security" / folder / "README.md").read_text(encoding="utf-8")
    sec = txt.split("## 3.", 1)[1].split("\n## ", 1)[0]
    rows = []
    for line in sec.splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if line.startswith("| ") and cells[0].isdigit():
            rows.append(cells[1:6])
    return rows


def node_info(L):
    if "services" not in L:
        L["services"] = readme_services(L["folder"])
    svc = {s[0]: s for s in L["services"]}
    missing = [n["svc"] for n in L["nodes"] if n.get("svc") and n["svc"] not in svc]
    if missing:
        raise SystemExit(f"{L['code']}: services not in the README table: {missing}")
    for n in L["nodes"]:
        s = svc.get(n.get("svc"))
        if s:
            n["info"] = {"Job here": s[1], "What it stops": s[2], "Hands to": s[3], "The one setting": s[4]}
            n.setdefault("role", "Taught in this episode")
        n.pop("svc", None)


def page(L, rel):
    data = {k: L[k] for k in ("code", "title", "summary", "status", "nodes", "edges", "paths", "zones", "acts",
                              "steps", "breakit", "tests", "howto", "playLabel", "width", "height") if k in L}
    data["footer"] = ('Solution report for the lab in <a href="../">' + html.escape(L["folder"]) + '</a> · '
                      'written report: <a href="solution-report.md">solution-report.md</a> · '
                      'Google Cloud only · SecureTechWithJKA')
    js = json.dumps(data, ensure_ascii=False).replace("</", "<\\/")
    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>{html.escape(L['code'])} · {html.escape(L['title'])}</title>
<link rel="stylesheet" href="{rel}docs/report/report.css">
</head><body>
<header id="hdr"></header>
<div class="bar" id="controls"></div>
<main><div id="stage"><svg id="diagram" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Architecture diagram"></svg><div id="legend"></div></div>
<aside id="panel"></aside></main>
<section><h2>Build, act by act</h2><table id="acts"></table>
<h2>Prove it works (from verify.md)</h2><table id="tests"></table></section>
<footer id="foot"></footer>
<script>window.D={js};</script>
<script src="{rel}docs/report/report.js"></script>
</body></html>
"""


def md_table(head, rows):
    out = ["| " + " | ".join(head) + " |", "|" + "---|" * len(head)]
    out += ["| " + " | ".join(str(c) for c in r) + " |" for r in rows]
    return "\n".join(out)


def report_md(L, url):
    s = [f"# {L['code']} · {L['title']}", "",
         f"**Solution report** · status: {L['status']} · interactive version: [solution-report.html]({url})", "",
         md_table(["", ""], [["**Company**", L["company"]], ["**The problem**", L["problem"]],
                             ["**What must stay true**", L["must"]], ["**Story shape**", L["shape"]],
                             ["**Episode**", L["episode"]]]), "", "---", "",
         "## 1. The business scenario", "", L["scenario"], "",
         "## 2. The solution, step by step", ""]
    s += [f"{i}. {t}" for i, t in enumerate(L["story"], 1)]
    s += ["", "## 3. Architecture", "", f"Play it: [solution-report.html]({url}). The text view:", "",
          "```text", L["diagram"].strip("\n"), "```", "",
          "## 4. Every service and its job", "",
          md_table(["Service", "Job in this solution", "What it stops", "Hands to", "The one setting"], L["services"]), "",
          "Stage props and badges: " + L["props"], "",
          "## 5. Design rules (what people get wrong)", ""]
    s += [f"- {r}" for r in L["rules"]]
    s += ["", "## 6. The AI in the mix", ""] + [f"- {a}" for a in L["ai"]]
    s += ["", "## 7. Break it", "", L["breakit_md"], "",
          "## 8. Build, act by act", "", md_table(["Act", "What gets built", "In the lab"],
                                                 [[f"{a['n']} · {a['title']}", a["build"], a["lab"]] for a in L["acts"]]), "",
          "## 9. Prove it works", "", md_table(["#", "Test", "Expected", "Result"],
                                               [[i, t[0], t[1], t[2] if len(t) > 2 else "not yet test-deployed"] for i, t in enumerate(L["tests"], 1)]), "",
          "## 10. What the lab contains", ""] + [f"- {c}" for c in L["contents"]]
    s += ["", "## 11. Still to check", ""] + [f"- {c}" for c in L["todo"]]
    s += ["", "## Sources", ""] + [f"- <{u}>" for u in L["sources"]]
    return "\n".join(s) + "\n"


def diagram_md(L, url):
    return (f"# Architecture · {L['code']}\n\nThe interactive diagram (play the request, step through the build, break it, "
            f"click any service) is [solution-report.html]({url}). The text view:\n\n```text\n{L['diagram'].strip(chr(10))}\n```\n")


def adr_md(L):
    a = L["adr"]
    return (f"# ADR-001 · {a['title']}\n\n**Status:** accepted (as taught in {L['code']})\n\n## Context\n\n{a['context']}\n\n"
            f"## Decision\n\n{a['decision']}\n\n## Alternatives considered\n\n" + "\n".join(f"- {x}" for x in a["alternatives"]) +
            f"\n\n## Consequences\n\n" + "\n".join(f"- {x}" for x in a["consequences"]) + "\n")


def threats_md(L):
    return (f"# Threat notes · {L['code']}\n\n" +
            md_table(["Threat", "Control in this solution", "What's left (residual risk)"], L["threats"]) + "\n")


def main():
    for p in sorted((ROOT / "docs/report/data").glob("t*.py")):
        L = load(p)
        node_info(L)
        arch = ROOT / "track1-networking-security" / L["folder"] / "architecture"
        arch.mkdir(parents=True, exist_ok=True)
        url = f"{PAGES}/track1-networking-security/{L['folder']}/architecture/solution-report.html"
        (arch / "solution-report.html").write_text(page(L, "../../../"), encoding="utf-8")
        (arch / "diagram.md").write_text(diagram_md(L, url), encoding="utf-8")
        (arch / "solution-report.md").write_text(report_md(L, url), encoding="utf-8")
        (arch / f"adr-001-{L['adr']['slug']}.md").write_text(adr_md(L), encoding="utf-8")
        (arch / "threat-notes.md").write_text(threats_md(L), encoding="utf-8")
        ids = {n["id"] for n in L["nodes"]}
        bad = [e for e in L["edges"] if e["from"] not in ids or e["to"] not in ids]
        bad += [x for st in L["steps"] + L["breakit"]["steps"] for x in st["nodes"] + st.get("off", []) if x not in ids]
        print(L["code"], "ok" if not bad else f"UNKNOWN IDS {bad}")


if __name__ == "__main__":
    main()
