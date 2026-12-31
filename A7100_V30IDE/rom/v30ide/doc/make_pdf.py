#!/usr/bin/env python3
"""Make ACT-Monitor-Vx.y.pdf from ACT-Monitor.md. The version of the ROM comes from title.s; the PDF of an older version is removed.

usage: make_pdf.py          needs the Python package "markdown" and Chromium or Chrome (variable CHROME, else searched in the path)
"""
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

import markdown

HERE = pathlib.Path(__file__).resolve().parent
REPOSITORY = "https://github.com/apollo630/ZVE-K2771/blob/main/A7100_V30IDE/rom/v30ide/doc/"
CSS = """
@page { size: A4; margin: 17mm 16mm 17mm 16mm;
        @bottom-left { content: "A7100 Confidence Test (ACT) and Monitor Commands - Reference Manual, ROM VERSION"; font: 8pt sans-serif; color: #666 }
        @bottom-right { content: counter(page) " / " counter(pages); font: 8pt sans-serif; color: #666 } }
body { font: 9.5pt/1.42 "Liberation Sans", Arial, sans-serif; color: #111; margin: 0 }
h1 { font-size: 19pt; margin: 0 0 4mm } h2 { font-size: 14pt; margin: 8mm 0 2mm; border-bottom: 0.4mm solid #333; padding-bottom: 1mm }
h3 { font-size: 11pt; margin: 6mm 0 1.5mm } h1, h2, h3, h3 + p { break-after: avoid }
p, ul, ol { margin: 0 0 2.2mm } li { margin: 0.6mm 0 }
p:has(+ table), p:has(+ pre), p:has(+ ul), p:has(+ ol) { break-after: avoid }
a { color: #14509b; text-decoration: none }
code, pre { font-family: "DejaVu Sans Mono", "Liberation Mono", monospace; font-size: 8pt }
code { background: #f1f1f1; padding: 0 0.6mm; white-space: pre-wrap }
pre { background: #f6f6f6; border: 0.2mm solid #ccc; padding: 2mm; break-inside: avoid; line-height: 1.25; margin: 0 0 3mm }
pre code { background: none; padding: 0; white-space: pre }
table { border-collapse: collapse; width: 100%; margin: 0 0 3.5mm }
th, td { border: 0.2mm solid #bbb; padding: 1mm 1.6mm; text-align: left; vertical-align: top }
td code { white-space: pre } td code.long { white-space: pre-wrap } th { background: #e9edf2 } tr { break-inside: avoid } table:not(:has(tbody tr:nth-child(9))) { break-inside: avoid } thead { display: table-header-group }
.toc { border: 0.2mm solid #ccc; padding: 2mm 4mm; columns: 2; margin: 3mm 0 } .toc ul { list-style: none; padding-left: 4mm; margin: 0 } .toc > ul { padding: 0 }
"""


def main():
    chrome = os.environ.get("CHROME") or next(filter(None, map(shutil.which, ("chromium", "chromium-browser", "google-chrome"))), None)
    if not chrome:
        sys.exit("no Chromium found, set the variable CHROME")
    version = re.search(r"V\d+\.\d+", (HERE.parent / "title.s").read_text(encoding="utf-8").split(".asciz")[1]).group()
    text = (HERE / "ACT-Monitor.md").read_text(encoding="utf-8")
    if "version " + version not in text:
        sys.exit("ACT-Monitor.md does not describe ROM " + version)
    pdf = HERE / ("ACT-Monitor-%s.pdf" % version)
    text = text.replace("\n## 1. ", "\n[TOC]\n\n## 1. ", 1)
    html = markdown.markdown(text, extensions=["tables", "fenced_code", "toc", "sane_lists"], extension_configs={"toc": {"toc_depth": "2-3"}},
                             tab_length=3)
    html = re.sub(r'href="(?!https?:|#)', 'href="' + REPOSITORY, html)     # links to other files lead to GitHub
    html = re.sub(r'<code>(?=[^<]{40})', '<code class="long">', html)      # in tables only long texts may be broken into two lines
    html = '<!DOCTYPE html><html lang="en"><meta charset="utf-8"><title>A7100 Confidence Test (ACT) and Monitor Commands - Reference Manual</title><style>%s</style><body>%s</body></html>' % (CSS.replace("ROM VERSION", "ROM " + version), html)
    page = HERE / "ACT.tmp.html"                                          # here, so that the pictures are found
    page.write_text(html, encoding="utf-8")
    try:
        with tempfile.TemporaryDirectory() as profile:
            subprocess.run([chrome, "--headless", "--no-sandbox", "--disable-gpu", "--user-data-dir=" + profile, "--no-pdf-header-footer",
                            "--print-to-pdf=" + str(pdf), page.as_uri()], check=True, stderr=subprocess.DEVNULL)
    finally:
        page.unlink()
    for old in HERE.glob("ACT-Monitor-V*.pdf"):
        if old != pdf:
            old.unlink()
    print("doc/" + pdf.name)


if __name__ == "__main__":
    main()
