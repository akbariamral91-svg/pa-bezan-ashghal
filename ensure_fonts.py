#!/usr/bin/env python3
"""فونت Vazirmatn را دانلود و در pubspec.yaml فعال می‌کند. اگر دانلود نشد، برنامه با فونت سیستم کار می‌کند (بدون خطا)."""
import os, re, sys, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(ROOT, 'assets', 'fonts')
FILES = ['Vazirmatn-Regular.ttf', 'Vazirmatn-Medium.ttf', 'Vazirmatn-Bold.ttf']
BASES = [
    'https://cdn.jsdelivr.net/npm/vazirmatn@33.0.3/fonts/ttf/',
    'https://raw.githubusercontent.com/rastikerdar/vazirmatn/master/fonts/ttf/',
    'https://github.com/rastikerdar/vazirmatn/raw/master/fonts/ttf/',
]

def fetch(name):
    path = os.path.join(DEST, name)
    if os.path.exists(path) and os.path.getsize(path) > 50000:
        return True
    for base in BASES:
        try:
            with urllib.request.urlopen(base + name, timeout=40) as r:
                data = r.read()
            if len(data) > 50000:
                open(path, 'wb').write(data)
                return True
        except Exception as e:
            print('  ×', base + name, type(e).__name__)
    return False

os.makedirs(DEST, exist_ok=True)
p = os.path.join(ROOT, 'pubspec.yaml')
s = open(p, encoding='utf-8').read()
if not all([fetch(f) for f in FILES]):
    print('! فونت دانلود نشد؛ از فونت پیش‌فرض سیستم استفاده می‌شود.')
    # بخش fonts را از pubspec برمی‌داریم تا نبودِ فایل باعث شکست ساخت نشود.
    s2 = re.sub(r'\n  fonts:\n(?:(?:    .*|\s*)\n?)*', '\n', s)
    if s2 != s:
        open(p, 'w', encoding='utf-8').write(s2.rstrip('\n') + '\n')
        print('✓ بخش fonts از pubspec.yaml حذف شد')
    sys.exit(0)

if re.search(r'^\s*fonts:', s, re.M) and 'asset: assets/fonts' in s and not re.search(r'^\s*#\s*fonts:', s, re.M):
    print('✓ fonts already enabled'); sys.exit(0)
block = '''
  fonts:
    - family: Vazirmatn
      fonts:
        - asset: assets/fonts/Vazirmatn-Regular.ttf
        - asset: assets/fonts/Vazirmatn-Medium.ttf
          weight: 500
        - asset: assets/fonts/Vazirmatn-Bold.ttf
          weight: 700
'''
# حذف بخش کامنت‌شده و افزودن بخش فعال
s = re.sub(r'\n\s*# ── فونت فارسی.*\Z', '\n', s, flags=re.S)
s = s.rstrip('\n') + '\n' + block
open(p, 'w', encoding='utf-8').write(s)
print('✓ Vazirmatn enabled')
