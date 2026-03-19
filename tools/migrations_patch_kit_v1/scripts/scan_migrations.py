#!/usr/bin/env python3
import re, os, json, argparse, pathlib

parser = argparse.ArgumentParser(description='Scan SQL migrations for unsafe extension operations')
parser.add_argument('--root', required=True, help='Root directory to scan (e.g., ./supabase/migrations)')
parser.add_argument('--out', default='./report', help='Output directory for findings')
parser.add_argument('--regex', default=None, help='Path to regexes.json (optional)')
args = parser.parse_args()

root = pathlib.Path(args.root)
out_dir = pathlib.Path(args.out)
out_dir.mkdir(parents=True, exist_ok=True)

# load regexes
regex_path = pathlib.Path(args.regex) if args.regex else pathlib.Path(__file__).parent / 'regexes.json'
with open(regex_path, 'r', encoding='utf-8') as f:
    patterns = json.load(f)

danger = [re.compile(p, re.IGNORECASE) for p in patterns['danger_patterns']]
warn = [re.compile(p, re.IGNORECASE) for p in patterns['warn_patterns']]

findings = []
for p in root.rglob('*.sql'):
    try:
        content = p.read_text(encoding='utf-8', errors='ignore')
    except Exception:
        continue
    lines = content.splitlines()
    for i, line in enumerate(lines, start=1):
        l = line.strip()
        for rx in danger:
            if rx.search(l):
                findings.append({
                    'file': str(p),
                    'line': i,
                    'severity': 'DANGER',
                    'pattern': rx.pattern,
                    'text': l
                })
        for rx in warn:
            if rx.search(l):
                findings.append({
                    'file': str(p),
                    'line': i,
                    'severity': 'WARN',
                    'pattern': rx.pattern,
                    'text': l
                })

# write JSON
json_path = out_dir / 'findings.json'
with open(json_path, 'w', encoding='utf-8') as f:
    json.dump(findings, f, ensure_ascii=False, indent=2)

# write Markdown report
md_path = out_dir / 'findings.md'
with open(md_path, 'w', encoding='utf-8') as f:
    f.write('# Scan Report — Unsafe Extension Operations\n\n')
    if not findings:
        f.write('No dangerous patterns found. ✅\n')
    else:
        for idx, item in enumerate(findings, start=1):
            f.write(f"## {idx}. [{item['severity']}] {item['file']}:{item['line']}\n\n")
            f.write('**Line:** ' + item['text'] + '\n\n')
            f.write('**Matched Pattern (regex):** `' + item['pattern'] + '`\n\n')
            # suggested fix hint
            hint = ''
            if 'graphql_public.graphql' in item['text'].lower():
                hint = (
                    '🔧 Suggestion: **Comment out** this line. Do **not** DROP/ALTER extension-owned function.\n\n'
                    'Use RLS/Policies on your own tables instead. If you need schema access, try:\n\n'
                    '```sql\nGRANT USAGE ON SCHEMA graphql_public TO service_role;\n-- Skip GRANT EXECUTE on graphql_public.graphql if not owner.\n```\n'
                )
            elif 'drop extension' in item['text'].lower() or 'alter extension' in item['text'].lower():
                hint = '🔧 Suggestion: Avoid altering/dropping extensions in migrations. Manage via DB admin, not app migrations.'
            elif 'grant execute on function graphql_public' in item['text'].lower():
                hint = '🔧 Suggestion: Remove this GRANT unless you are the owner. Prefer controlling access via GraphQL service & RLS.'
            f.write(hint + '\n\n')

print(f"Wrote {json_path} and {md_path}")
