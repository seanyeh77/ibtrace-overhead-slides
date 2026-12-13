#!/usr/bin/env python3
"""Fast checks of the slide sources, no browser (runs in pre-commit and CI; the browser checker is check-all.sh).

Reports:
  deck-class   a rule in styles/ or layouts/ scoped to one deck's class (.adv, .ov, ...). Shared rules must hold for
               every deck; a rule that truly belongs to one deck carries the comment /* deck-only */ on its line.
  small        a literal font-size under 22 px in styles/ or layouts/ (footer, chapter label, code and SVG excepted)
  symbol       circled numbers, arrows or check marks in slide text, components or diagram data; full-width brackets
               or slash in SVG <text> lines and in utils/ (diagram data). Presenter notes (<!-- -->) are not checked;
               text a component draws from a JS array into SVG is only caught by the browser checker.
Exit 1 if anything is reported.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SKIP_MD = re.compile(r'^(NOTES|SCRIPT|BRIEF|OUTLINE|README)')
out = []


def deck_md():
    for p in sorted(ROOT.glob('*.md')) + sorted(ROOT.glob('*/*.md')):
        if 'node_modules' not in p.parts and not SKIP_MD.match(p.name):
            yield p


# deck classes: every class named in a slide's frontmatter
classes = set()
for p in deck_md():
    for m in re.finditer(r'^class:\s*(.+)$', p.read_text(errors='replace'), re.M):
        classes.update(c for c in m.group(1).split() if re.fullmatch(r'[\w-]+', c))

css_files = sorted((ROOT / 'styles').glob('*.css')) + sorted((ROOT / 'layouts').glob('*.vue'))
EXEMPT_SMALL = re.compile(r'tb-foot|tb-chap|slidev-code|acp-|svg|\.dg\b|\.chart\b|katex')
for p in css_files:
    text = p.read_text(errors='replace')
    for m in re.finditer(r'([^{}]+)\{([^{}]*)\}', text):
        sel, body = m.group(1), m.group(2)
        line = text.count('\n', 0, m.start(2)) + 1
        sel_last = sel.strip().split('\n')[-1].strip()
        if sel_last.startswith(('/*', '@', '<')) or not sel_last:
            continue
        rule_line = text[text.rfind('\n', 0, m.start()) + 1:text.find('\n', m.end()) if text.find('\n', m.end()) > 0 else len(text)]
        if classes and re.search(r'(^|[\s,(])\.(' + '|'.join(map(re.escape, sorted(classes))) + r')\b', sel_last) \
                and 'deck-only' not in rule_line:
            out.append((p, line, 'deck-class', sel_last[:70]))
        if not EXEMPT_SMALL.search(sel_last):
            for fs in re.findall(r'font-size:\s*(\d+(?:\.\d+)?)px', body):
                if float(fs) < 22:
                    out.append((p, line, 'small', f'{fs} px  {sel_last[:60]}'))

SYM = re.compile(r'[①-⑳❶-❿→←✓✔✅]')
FW = re.compile(r'[（）／]')
for p in list(deck_md()):
    text = re.sub(r'<!--.*?-->', lambda m: '\n' * m.group(0).count('\n'), p.read_text(errors='replace'), flags=re.S)
    for i, l in enumerate(text.split('\n'), 1):
        if SYM.search(l):
            out.append((p, i, 'symbol', l.strip()[:70]))
for p in sorted((ROOT / 'components').glob('*.vue')) + sorted((ROOT / 'utils').glob('*.js')):
    text = p.read_text(errors='replace')
    for i, l in enumerate(text.split('\n'), 1):
        code = re.sub(r'//.*$|/\*.*?\*/|<!--.*?-->', '', l)
        drawn = p.parent.name == 'utils' or re.search(r'<(text|tspan)\b', code)
        if SYM.search(code) or (drawn and FW.search(code)):
            out.append((p, i, 'symbol', l.strip()[:70]))

for p, line, kind, detail in out:
    print(f'{p.relative_to(ROOT)}:{line}  {kind:<10} {detail}')
print(f'{len(out)} problem(s)')
sys.exit(1 if out else 0)
