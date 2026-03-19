#!/usr/bin/env python3
import re, os, argparse, pathlib, shutil

parser = argparse.ArgumentParser(description='Apply safe patches to SQL migrations (comment dangerous extension ops)')
parser.add_argument('--root', required=True, help='Root directory of migrations')
parser.add_argument('--backup', required=True, help='Backup directory to store original files')
parser.add_argument('--dry-run', action='store_true', help='Show changes without writing files')
parser.add_argument('--regex', default=None, help='Path to regexes.json (optional)')
args = parser.parse_args()

root = pathlib.Path(args.root)
backup_dir = pathlib.Path(args.backup)
backup_dir.mkdir(parents=True, exist_ok=True)

regex_path = pathlib.Path(args.regex) if args.regex else pathlib.Path(__file__).parent / 'regexes.json'
import json
with open(regex_path, 'r', encoding='utf-8') as f:
    patterns = json.load(f)

danger = [re.compile(p, re.IGNORECASE) for p in patterns['danger_patterns']]

PATCH_MARK = '-- PATCH: commented (extension-owned object / insufficient ownership) '

changed = []
for p in root.rglob('*.sql'):
    try:
        content = p.read_text(encoding='utf-8')
    except Exception:
        continue
    lines = content.splitlines()
    modified = False
    new_lines = []
    for line in lines:
        lstrip = line.lstrip()
        line_out = line
        if not lstrip.startswith('--'):
            for rx in danger:
                if rx.search(lstrip):
                    line_out = PATCH_MARK + line
                    modified = True
                    break
        new_lines.append(line_out)
    if modified:
        changed.append(str(p))
        if not args.dry_run:
            # backup
            rel = p.relative_to(root)
            dst = backup_dir / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(p, dst)
            # write file
            p.write_text('\n'.join(new_lines), encoding='utf-8')

print('Changed files:' if changed else 'No changes needed.')
for c in changed:
    print(' -', c)
