"""Join the hard-wrapped lines of a Markdown file in place.

GitHub renders every line break of a release body as a <br>, so text wrapped
at ~90 columns in CHANGELOG.md breaks in the middle of sentences there.  A
line is joined to the one before it unless either is blank, it starts a new
block (heading, list item, table row, quote, fence), or it is inside a fence.
"""
import re
import sys

NEW_BLOCK = re.compile(r"^\s*([-*+] |\d+[.)] |#|\||>|```)")


def unwrap(text):
    out = []
    fence = False
    for line in text.split("\n"):
        if line.lstrip().startswith("```"):
            fence = not fence
            out.append(line)
            continue
        if (not fence and out and out[-1].strip() and line.strip()
                and not out[-1].lstrip().startswith("```")
                and not out[-1].lstrip().startswith("|")
                and not NEW_BLOCK.match(line)):
            out[-1] = out[-1].rstrip() + " " + line.strip()
        else:
            out.append(line)
    return "\n".join(out)


for path in sys.argv[1:]:
    with open(path, encoding="utf-8") as f:
        text = f.read()
    with open(path, "w", encoding="utf-8") as f:
        f.write(unwrap(text))
