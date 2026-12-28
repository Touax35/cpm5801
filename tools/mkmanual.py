#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)
"""Build the CP/M-5801 manual (PDF) from the Markdown pages of docs/.

Usage: mkmanual.py OUTPUT.pdf

It handles the Markdown that docs/ uses: headings, paragraphs, lists,
tables, fenced code, inline code, bold and links. It needs XeLaTeX.
"""
import os
import re
import shutil
import subprocess
import sys

DOCS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs")

# (part title, pages). A part without a title is front or back matter.
BOOK = [
    (None, ["manual/introduction.md"]),
    ("Installation and operation", [
        "install.md", "user-guide.md",
        "tutorials/01-first-session.md", "tutorials/02-first-program.md",
        "tutorials/03-debugging.md", "tutorials/04-files-and-disks.md"]),
    ("Software and hardware details", [
        "manual/software-details.md", "reference/programming.md",
        "reference/machine.md", "manual/hardware.md"]),
    ("CP/M reference", [
        "reference/commands.md", "reference/utilities.md",
        "reference/asm-language.md", "examples/README.md"]),
    ("Tiny BASIC", [
        "tutorials/05-tiny-basic.md",
        "tbasic/README.md", "tbasic/01-start.md", "tbasic/02-lessons.md",
        "tbasic/03-programs.md", "tbasic/04-reference.md",
        "tbasic/05-errors.md", "tbasic/06-techniques.md",
        "tbasic/07-quick-reference.md", "tbasic/08-glossary.md",
        "reference/tbasic.md"]),
    ("Software utilities", ["manual/host-tools.md"]),
    ("Appendices", ["manual/ascii.md", "glossary.md"]),
]
PAGES = [p for _, pages in BOOK for p in pages]

PREAMBLE = r"""\documentclass[10pt,openany,oneside]{report}
\usepackage[a4paper,margin=24mm]{geometry}
\usepackage{fontspec,longtable,array,booktabs,fvextra,fancyhdr,titlesec}
\usepackage{tocloft,pdfpages}
\setlength{\cftsecnumwidth}{3em}
\usepackage[hidelinks,bookmarksnumbered]{hyperref}
\IfFontExistsTF{Menlo}{\setmonofont{Menlo}[Scale=0.85]}{}
\titleformat{\chapter}{\Huge\bfseries}{\thechapter}{1em}{}
\titlespacing*{\chapter}{0pt}{0pt}{20pt}
\setlength{\parindent}{0pt}
\setlength{\parskip}{6pt plus 2pt}
\setlength{\emergencystretch}{3em}
\pagestyle{fancy}\fancyhf{}
\fancyhead[L]{CP/M-5801 manual}\fancyhead[R]{\nouppercase{\leftmark}}
\fancyfoot[C]{\thepage}
\setlength{\headheight}{14pt}
\setcounter{tocdepth}{1}
\DefineVerbatimEnvironment{code}{Verbatim}{fontsize=\small,breaklines,frame=leftline,framesep=8pt}
\begin{document}
\begin{titlepage}
\vspace*{40mm}
{\fontsize{44}{50}\selectfont\bfseries CP/M-5801\par}
\vspace{8mm}
{\LARGE CP/M 2.2 for the Sharp LH5801\par}
\vspace{4mm}
{\Large Installation, operation and reference manual\par}
\vfill
{Copyright \textcopyright{} 2026 Lionel Tchernatinsky (lionel@tchernatins.ky)\par
License: GPL-3.0-or-later\par
CP/M is a trademark of its owner. The plan of this manual follows the plan of the Microsoft SoftCard manual. This manual is not a product of Microsoft, Digital Research or Sharp.\par}
\end{titlepage}
\pagenumbering{roman}
\tableofcontents
\clearpage
\pagenumbering{arabic}
"""

SPECIAL = {"\\": r"\textbackslash{}", "{": r"\{", "}": r"\}", "$": r"\$",
           "&": r"\&", "#": r"\#", "%": r"\%", "_": r"\_",
           "^": r"\textasciicircum{}", "~": r"\textasciitilde{}",
           "<": r"\textless{}", ">": r"\textgreater{}", "|": r"\textbar{}",
           '"': r"\textquotedbl{}", "'": r"\textquotesingle{}",
           "-": "-{}", "`": r"\textasciigrave{}"}


def esc(text):
    return "".join(SPECIAL.get(c, c) for c in text)


def slug(title):
    """The anchor that a Markdown viewer gives to a heading."""
    title = re.sub(r"[^\w\- ]", "", title.lower())
    return title.replace(" ", "-")


INLINE = re.compile(r"``\s?(.+?)\s?``|`([^`]*)`|\*\*(.+?)\*\*|\[([^\]]+)\]\(([^)]+)\)")


def inline(text, page):
    out, pos = [], 0
    for m in INLINE.finditer(text):
        out.append(esc(text[pos:m.start()]))
        pos = m.end()
        code = m.group(1) if m.group(1) is not None else m.group(2)
        if code is not None:
            # allow a line break after a separator in a long name
            body = re.sub(r"([/.=,:])", r"\1\\allowbreak{}", esc(code))
            out.append(r"\texttt{" + body + "}")
        elif m.group(3) is not None:
            out.append(r"\textbf{" + inline(m.group(3), page) + "}")
        else:
            out.append(link(m.group(4), m.group(5), page))
    out.append(esc(text[pos:]))
    return "".join(out)


def link(label, url, page):
    text = inline(label, page)
    if "://" in url:
        return r"\href{" + url.replace("#", r"\#").replace("%", r"\%") + "}{" + text + "}"
    path, _, anchor = url.partition("#")
    target = os.path.normpath(os.path.join(os.path.dirname(page), path)) if path else page
    if target not in PAGES:
        return text  # a file that is not in the book
    key = target + ("#" + anchor if anchor else "")
    return (r"\hyperref[" + key.replace("#", ":") + "]{" + text +
            r"} (page \pageref*{" + key.replace("#", ":") + "})")


def cells(line):
    parts = re.split(r"(?<!\\)\|", line.strip())[1:-1]
    return [p.strip().replace("\\|", "|") for p in parts]


def table(rows, page):
    head, body = cells(rows[0]), [cells(r) for r in rows[2:]]
    n = len(head)
    # column widths: a narrow column holds its longest word, the other
    # columns share the rest by the length of their longest cell
    cols = [[r[i] for r in [head] + body if i < len(r)] for i in range(n)]
    word = [max((len(w) for c in col for w in c.replace("`", "").split()),
                default=1) for col in cols]
    need = [min(0.5, (w + 2) / 80) for w in word]
    size = [min(60, max(len(c) for c in col)) for col in cols]
    rest = max(0.0, 1.0 - sum(need))
    width = [d + rest * s / max(1, sum(size)) for d, s in zip(need, size)]
    spec = "".join(
        r">{\raggedright\arraybackslash}p{\dimexpr %.3f\linewidth-2\tabcolsep\relax}"
        % (w / sum(width)) for w in width)

    def row(r, bold=False):
        r = (r + [""] * n)[:n]
        fmt = r"\textbf{%s}" if bold else "%s"
        return " & ".join(fmt % inline(c, page) for c in r) + r" \\"

    size_cmd = r"\footnotesize" if n > 4 else r"\small"
    return "\n".join(
        [r"{" + size_cmd, r"\begin{longtable}{@{}" + spec + "@{}}", r"\toprule",
         row(head, True), r"\midrule", r"\endhead"] +
        [row(r) for r in body] + [r"\bottomrule", r"\end{longtable}}"])


ITEM = re.compile(r"^( *)([-*]|\d+\.) +(.*)$")


def schematic(work):
    """The KiCad schematic as pages of the book, if kicad-cli is there."""
    cli = os.environ.get("KICAD_CLI") or next((p for p in [
        os.path.expanduser("~/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli"),
        "/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli",
        "/usr/bin/kicad-cli"] if os.path.exists(p)), None)
    if cli:
        source = os.path.join(DOCS, "..", "machine", "kicad", "cpm5801.kicad_sch")
        run = subprocess.run(
            [cli, "sch", "export", "pdf", "-o",
             os.path.join(work, "schematic.pdf"), os.path.abspath(source)],
            capture_output=True)
        if run.returncode == 0:
            return r"\includepdf[pages=-,landscape,pagecommand={}]{schematic.pdf}"
    print("mkmanual: no kicad-cli, the schematic is not in the manual")
    return esc("This copy of the manual was built without KiCad, so it "
               "does not show the schematic.")


def convert(page, work):
    with open(os.path.join(DOCS, page), encoding="utf-8") as f:
        lines = f.read().split("\n")
    out, lists, seen, i = [], [], {}, 0

    def close(indent=-1):
        while lists and lists[-1][0] > indent:
            out.append(r"\end{%s}" % lists.pop()[1])

    while i < len(lines):
        line = lines[i]
        stripped = line.strip()
        if stripped.startswith("<!--"):
            include = re.match(r"<!-- include: (\S+) -->", stripped)
            if include:
                path = os.path.join(DOCS, os.path.dirname(page), include.group(1))
                with open(path, encoding="utf-8") as f:
                    out += [r"\begin{code}", f.read().rstrip(), r"\end{code}"]
            elif stripped == "<!-- schematic -->":
                out.append(schematic(work))
            i += 1
            continue
        if stripped.startswith("```"):
            margin = len(line) - len(line.lstrip())
            if not margin:
                close()
            i += 1
            out.append(r"\begin{code}")
            while not lines[i].strip().startswith("```"):
                out.append(lines[i][margin:])
                i += 1
            out.append(r"\end{code}")
            i += 1
            continue
        heading = re.match(r"^(#{1,4}) +(.*)$", line)
        item = ITEM.match(line)
        if heading:
            close()
            level, title = len(heading.group(1)), heading.group(2)
            command = ["chapter", "section", "subsection", "subsubsection"][level - 1]
            plain = title.replace("`", "")
            anchor = slug(plain)
            count = seen.get(anchor, 0)
            seen[anchor] = count + 1
            if count:
                anchor += "-%d" % count
            shown = re.sub(r"^\d+\. ", "", title) if level == 1 else title
            out.append(r"\%s{%s}" % (command, inline(shown, page)))
            if level == 1:
                out.append(r"\label{%s}" % page)
            out.append(r"\label{%s:%s}" % (page, anchor))
        elif stripped.startswith("|"):
            close()
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                rows.append(lines[i])
                i += 1
            out.append(table(rows, page))
            continue
        elif item:
            indent = len(item.group(1))
            kind = "enumerate" if item.group(2)[0].isdigit() else "itemize"
            close(indent)
            if not lists or lists[-1][0] < indent:
                lists.append((indent, kind))
                out.append(r"\begin{%s}" % kind)
                if kind == "enumerate":
                    start = int(item.group(2)[:-1])
                    if start != 1:
                        out.append(r"\setcounter{enum%s}{%d}" % (
                            "i" * sum(k == kind for _, k in lists), start - 1))
            out.append(r"\item{} " + inline(item.group(3), page))
        elif not stripped:
            out.append("")
        else:
            if lists and not line.startswith(" ") and not lines[i - 1].strip():
                close()
            out.append(inline(stripped, page))
        i += 1
    close()
    return "\n".join(out)


def latex(work):
    out = [PREAMBLE]
    for title, pages in BOOK:
        if title == "Appendices":
            out.append(r"\appendix" + "\n" + r"\part*{Appendices}" + "\n" +
                       r"\addcontentsline{toc}{part}{Appendices}")
        elif title:
            out.append(r"\part{%s}" % esc(title))
        out.extend(convert(p, work) for p in pages)
    out.append(r"\end{document}")
    return "\n\n".join(out) + "\n"


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    if not shutil.which("xelatex"):
        sys.exit("mkmanual: xelatex not found")
    pdf = os.path.abspath(sys.argv[1])
    work = os.path.splitext(pdf)[0] + ".tex.d"
    os.makedirs(work, exist_ok=True)
    with open(os.path.join(work, "manual.tex"), "w", encoding="utf-8") as f:
        f.write(latex(work))
    cmd = ["xelatex", "-interaction=nonstopmode", "-halt-on-error", "manual.tex"]
    for _ in range(3):  # contents and page references settle in three runs
        run = subprocess.run(cmd, cwd=work, capture_output=True, text=True,
                             errors="replace")
        if run.returncode:
            sys.exit("mkmanual: xelatex failed\n" + run.stdout[-3000:])
    shutil.copyfile(os.path.join(work, "manual.pdf"), pdf)
    print(pdf)


if __name__ == "__main__":
    main()
