#!/usr/bin/env python3
"""Make ../docs/Bus-Access-Vx.y.pdf from ../docs/Bus-Access.md. The version comes from the document; the PDF of an older version is removed.
In the columns "Card and chips" every "**CARD:** chips" becomes a coloured box.

usage: make_bus_access_pdf.py     needs the Python package "markdown" and Chromium or Chrome (variable CHROME, else searched in the path)
Before, draw the pictures again if they have changed (gen_bus_overview.py)."""
import html as htmllib
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

import markdown

DOCS = pathlib.Path(__file__).resolve().parent.parent / "docs"
REPOSITORY = "https://github.com/apollo630/ZVE-K2771/blob/main/A7100_RASPI/docs/"
TITLE = "A7100: bus accesses of the K2771 in the original and with the Raspberry Pi card"
BOX = {"ZVE": ("#dbe9f7", "#2a6aa8"), "OPS": ("#fdeee3", "#c2571a"), "FPGA": ("#dcebdc", "#2f7d43"), "Raspberry Pi": ("#e6dcf3", "#6a3fa0")}
OTHER = ("#e4e8ec", "#51606f")                     # KES, KGS, ASP
CSS = """
@page { size: A4 landscape; margin: 11mm 12mm 13mm 12mm;
        @bottom-left { content: "TITLE, VERSION"; font: 7.5pt sans-serif; color: #666 }
        @bottom-right { content: counter(page) " / " counter(pages); font: 7.5pt sans-serif; color: #666 } }
body { font: 8.6pt/1.33 "DejaVu Sans", Arial, sans-serif; color: #1d2733; margin: 0 }
h1 { font-size: 16pt; margin: 0 0 3mm } h2 { font-size: 13pt; margin: 0 0 2mm; break-before: page; break-after: avoid }
p, ul, ol { margin: 0 0 2.2mm } li { margin: .5mm 0 } a { color: #14509b; text-decoration: none }
code { font-family: inherit } img { width: 100%; max-height: 172mm; object-fit: contain }
table { border-collapse: collapse; width: 100%; margin: 0 0 3mm } tr { break-inside: avoid } thead { display: table-header-group }
th { background: #28435e; color: #fff; text-align: left; padding: 1.3mm 2mm }
td { border-bottom: .25mm solid #c6ced6; padding: 1.2mm 2mm; vertical-align: top }
.cmp { font-size: 8pt; line-height: 1.27; table-layout: fixed }
.cmp td:nth-child(1) { font-weight: bold } .cmp td:nth-child(2) { font-weight: bold }
.cmp th:nth-child(1) { width: 3mm } .cmp th:nth-child(2) { width: 27mm } .cmp th:nth-child(3), .cmp th:nth-child(5) { width: 34mm }
.cmp td:nth-child(5), .cmp th:nth-child(5) { border-left: .6mm solid #28435e }
.b { border: .4mm solid; border-radius: 1mm; padding: .4mm 1.4mm; margin-bottom: .7mm; font-size: 7.4pt; line-height: 1.22 }
"""


def boxes(cell):
    out = ""
    for part in re.split(r"<br\s*/?>", cell):
        m = re.fullmatch(r"\s*<strong>([^<]+):</strong>\s*(.*?)\s*", part, re.S)
        if not m:
            return cell
        fill, edge = BOX.get(m[1], OTHER)
        out += '<div class="b" style="background:%s;border-color:%s"><b>%s</b><br>%s</div>' % (fill, edge, m[1], m[2])
    return out


def table(m):
    text = m[0]
    if "<th>Card and chips</th>" not in text:
        return text

    def row(r):
        cells = re.findall(r"<td>(.*?)</td>", r[0], re.S)
        for i in (2, 4):
            cells[i] = boxes(cells[i])
        return "<tr>" + "".join("<td>%s</td>" % c for c in cells) + "</tr>"
    head, body = text.split("<tbody>")
    return head.replace("<table>", '<table class="cmp">') + "<tbody>" + re.sub(r"<tr>.*?</tr>", row, body, flags=re.S)


def main():
    chrome = os.environ.get("CHROME") or next(filter(None, map(shutil.which, ("chromium", "chromium-browser", "google-chrome"))), None)
    if not chrome:
        sys.exit("no Chromium found, set the variable CHROME")
    text = (DOCS / "Bus-Access.md").read_text(encoding="utf-8")
    version = "V" + re.search(r"^Version (\d+\.\d+)", text, re.M)[1]
    html = markdown.markdown(text, extensions=["tables", "toc", "sane_lists"])
    html = re.sub(r"<table>.*?</table>", table, html, flags=re.S)
    html = re.sub(r'href="(?!https?:|#)', 'href="' + REPOSITORY, html)        # links to other files lead to GitHub
    css = CSS.replace("TITLE", TITLE).replace("VERSION", version)
    html = '<!DOCTYPE html><html lang="en"><meta charset="utf-8"><title>%s</title><style>%s</style><body>%s</body></html>' % (htmllib.escape(TITLE), css, html)
    pdf, page = DOCS / ("Bus-Access-%s.pdf" % version), DOCS / "Bus-Access.tmp.html"    # here, so that the pictures are found
    page.write_text(html, encoding="utf-8")
    try:
        with tempfile.TemporaryDirectory() as profile:
            subprocess.run([chrome, "--headless", "--no-sandbox", "--disable-gpu", "--user-data-dir=" + profile, "--no-pdf-header-footer",
                            "--print-to-pdf=" + str(pdf), page.as_uri()], check=True, stderr=subprocess.DEVNULL)
    finally:
        page.unlink()
    for old in DOCS.glob("Bus-Access-V*.pdf"):
        if old != pdf:
            old.unlink()
    print("docs/" + pdf.name)


if __name__ == "__main__":
    main()
