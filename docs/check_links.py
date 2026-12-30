#!/usr/bin/env python3
"""Checks all relative links in the Markdown files of the repository: does the file exist, does the heading (#anchor) exist?
Run it after every change of file names or headings. The exit status is 1 if a link is broken.

Usage: python3 docs/check_links.py
"""
import os
import re
import subprocess
import sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))


def slug(heading):
    """Anchor that GitHub makes from a heading."""
    heading = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", heading).replace("`", "").strip().lower()
    return re.sub(r"[^\w\- ]", "", heading).replace(" ", "-")


def anchors(path, cache={}):
    if path not in cache:
        found, count, code = set(), {}, False
        for line in open(path, encoding="utf-8"):
            if line.startswith("```"):
                code = not code
            m = re.match(r"#+ (.*)", line)
            if m and not code:
                s = slug(m[1])
                found.add("%s-%d" % (s, count[s]) if s in count else s)
                count[s] = count.get(s, 0) + 1
            found.update(re.findall(r'(?:id|name)="([^"]+)"', line))
        cache[path] = found
    return cache[path]


def main():
    files = subprocess.check_output(["git", "ls-files", "-co", "--exclude-standard", "*.md"], text=True).split("\n")[:-1]
    links = broken = 0
    for path in filter(os.path.exists, files):
        for number, line in enumerate(open(path, encoding="utf-8"), 1):
            for link in re.findall(r"\]\(([^)\s]+)\)", line):
                if re.match(r"\w+:", link):
                    continue
                links += 1
                target, _, anchor = link.partition("#")
                target = os.path.normpath(os.path.join(os.path.dirname(path), target)) if target else path
                if not os.path.exists(target) or anchor and target.endswith(".md") and anchor not in anchors(target):
                    broken += 1
                    print("%s:%d: %s" % (path, number, link))
    print("%d links, %d broken" % (links, broken))
    return broken > 0


if __name__ == "__main__":
    sys.exit(main())
