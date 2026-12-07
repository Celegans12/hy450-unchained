"""Build the public repo tree from the private project folder, allow-list only, with redaction.

usage: python3 -I 143_make_public_repo.py <project-root> <dest>
Never copied: backup*, keys, KEY-BACKUP*, ota/, downloads/, quarantine/, vendor-fw/, sitecopy/, built binaries,
vendor firmware data, decompiled vendor/malware code, disassembly, raw device dumps.
"""
import os, re, sys, shutil, fnmatch

SRC, DST = sys.argv[1], sys.argv[2]

# (source glob relative to SRC, destination prefix) -- first match wins; DENY checked before.
ALLOW = [
    ('wiki/*.md', 'docs/'),
    ('public/**/*.md', ''),   # hand-written public pages (guide/, ...): published without the 'public/' prefix
    ('re/*/REPORT.md', 're/'), ('re/*/*.md', 're/'),
    ('re/**/*.sh', 're/'), ('re/**/*.py', 're/'), ('re/vendor-drivers/ghidra/*.java', 're/'),  # our Ghidra scripts only
    ('re/selinux/*.draft', 're/'),
    ('device-audit/*.sh', 'device-audit/'), ('device-audit/*.py', 'device-audit/'), ('device-audit/*.ps1', 'device-audit/'),
    ('mods/kernel/*.py', 'mods/'),
    ('mods/firmware/*.sh', 'mods/'), ('mods/firmware/*.py', 'mods/'), ('mods/firmware/*.md', 'mods/'),
    ('mods/guard/*.sh', 'mods/'), ('mods/guard/AndroidManifest.xml', 'mods/'), ('mods/guard/src/**', 'mods/'),
    ('mods/guard/stubs/**', 'mods/'), ('mods/guard/res/**', 'mods/'),
    ('mods/hardening-module/**', 'mods/'),
    ('mods/webview-overlay/*.sh', 'mods/'), ('mods/webview-overlay/*.xml', 'mods/'),
    ('mods/webview-repack/*.sh', 'mods/'), ('mods/webview-repack/*.py', 'mods/'),
    ('mods/kernel/*.sh', 'mods/'), ('mods/kernel/*.md', 'mods/'),
    ('mods/kernel/hy450fix/**', 'mods/'), ('mods/kernel/hello/**', 'mods/'), ('mods/kernel/initcheck/**', 'mods/'),
    ('mods/kernel/tools/*.c', 'mods/'),
    ('mods/kernel/mali/*.sh', 'mods/'), ('mods/kernel/mali/patches-*/**', 'mods/'),
    ('mods/kernel/mali/overlay-*/**', 'mods/'),
    ('mods/kernel/mali/out-*/SHA256SUMS', 'mods/'),
    ('mods/mainline-hy450/arch/**', 'mods/'), ('mods/mainline-hy450/boards/**', 'mods/'),
    ('mods/mainline-hy450/u-boot/**', 'mods/'), ('mods/mainline-hy450/out/BUILD.txt', 'mods/'),
    ('mods/mainline-hy450/patches-av1/**', 'mods/'), ('mods/mainline-hy450/usbhost/**', 'mods/'),   # 2026-12-07: AV1 kernel patches, FEL preinit/logger
    ('mods/mainline-hy450/out/SHA256SUMS', 'mods/'), ('mods/mainline-hy450/out/*.its', 'mods/'),
    ('mods/android-hy450/**', 'mods/'),   # Android 17 device tree, n2s project, README (text only)
    ('mods/gpu-android/*.ini', 'mods/'), ('mods/gpu-android/SHA256SUMS', 'mods/'),
]
DENY = ['backup*', '*/keys/*', 'mods/keys/**', 'KEY-BACKUP*', 'ota/**', 'downloads/**', 'quarantine/**',
        'vendor-fw/**', 'sitecopy/**', 're/malware/src/**', 're/malware/apk*/**', 're/malware/jadx*/**',
        're/malware/work/**', 're/vendor-apps/src/**', 're/vendor-apps/**/*.java', 're/vendor-drivers/src-*/**', 're/vendor-drivers/out/**',
        '*.zip', '*.apk', '*.idsig', '*.ko', '*.img', '*.bin', '*.fex', '*.dtb', '*.tar.xz', '*.so', '*.dis', '*.jar']
TEXT = {'.md', '.sh', '.py', '.java', '.c', '.h', '.xml', '.prop', '.rc', '.ini', '.txt', '.patch', '.dts', '.dtsi',
        '.config', '.env', '.its', '', '.draft', '.kl', '.ps1', '.mk', '.bp', '.rs', '.options', '.hy450',
        '.panfrost', '.mali'}  # modules.blocklist.panfrost / .mali (device tree)

REDACT = [
    (re.compile(r'HYTY\d{12}'), 'HYTY************'),                      # unit serial
    (re.compile(r'(?i)[A-Z]:[\\/]Users[\\/]user[\\/]projector'), '<project>'),
    (re.compile(r'<project>'), '<project>'),
    (re.compile(r'(?i)[A-Z]:[\\/]Users[\\/]user'), '<home>'),
    (re.compile(r'<home>'), '<home>'),
    (re.compile(r'~\b'), '~'),
    (re.compile(r'\bomer_\b|\bomer\b'), 'user'),
    (re.compile(r'(?i)<email> '<email>'),
    (re.compile(r'\b192\.168\.\d{1,3}\.\d{1,3}\b'), '<projector-ip>'),
    # MAC addresses (exactly six octets, not part of a longer fingerprint)
    (re.compile(r'(?<![0-9A-Fa-f]:)(?<![0-9A-Fa-f])((?:[0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2})(?![:-]?[0-9A-Fa-f])'),
     'xx:xx:xx:xx:xx:xx'),
]

def match(rel, pat):
    return fnmatch.fnmatch(rel, pat) or (pat.endswith('/**') and rel.startswith(pat[:-3] + '/'))

copied, skipped_big = 0, []
if os.path.isdir(DST):
    for name in os.listdir(DST):
        if name not in ('.git', 'README.md', 'LICENSE', 'LICENSE-docs', 'ROADMAP.md', 'SECURITY.md',
                        'CONTRIBUTING.md', '.gitignore', 'assets'):
            p = os.path.join(DST, name)
            shutil.rmtree(p) if os.path.isdir(p) else os.remove(p)
for root, dirs, files in os.walk(SRC):
    relroot = os.path.relpath(root, SRC).replace('\\', '/')
    if relroot == '.': relroot = ''
    if relroot.split('/')[0] in ('hy450-open', '.git'): dirs[:] = []; continue
    for f in files:
        rel = (relroot + '/' + f).lstrip('/')
        if any(match(rel, d) for d in DENY): continue
        rule = next((r for r in ALLOW if match(rel, r[0])), None)
        if not rule: continue
        out_rel = rel[len('wiki/'):] if rel.startswith('wiki/') else rel
        if rel.startswith('public/'):
            out_rel = rel[len('public/'):]
        if rel.startswith('wiki/'):
            out_rel = 'docs/' + ('wiki-index.md' if f == 'README.md' else f)
        src_path, dst_path = os.path.join(root, f), os.path.join(DST, out_rel)
        if os.path.getsize(src_path) > 2 * 1024 * 1024: skipped_big.append(rel); continue
        os.makedirs(os.path.dirname(dst_path), exist_ok=True)
        ext = os.path.splitext(f)[1].lower()
        if ext in TEXT:
            try:
                s = open(src_path, encoding='utf-8').read()
            except UnicodeDecodeError:
                continue
            for rx, rep in REDACT: s = rx.sub(rep, s)
            open(dst_path, 'w', encoding='utf-8', newline='\n').write(s)
        else:
            continue   # non-text files are not published
        copied += 1
print(f'copied {copied} files; skipped (>2 MB): {skipped_big}')
