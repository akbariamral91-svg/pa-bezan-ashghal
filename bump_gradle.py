#!/usr/bin/env python3
"""پشتیبان: اگر ساخت اول با قالب قدیمی‌تر Gradle/AGP شکست خورد، نسخه‌ها را بالا می‌برد.
اجرا از ریشهٔ پروژه:  python3 tool/bump_gradle.py
"""
import os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AND = os.path.join(ROOT, 'android')
AGP, KOTLIN, GRADLE = '8.7.3', '1.9.25', '8.9'

def ver(v):
    return tuple(int(x) for x in re.findall(r'\d+', v)[:3])

def bump(path, pattern, new, flags=0):
    if not os.path.exists(path):
        return False
    s = open(path, encoding='utf-8').read()
    def rep(m):
        return m.group(0) if ver(m.group(2)) >= ver(new) else m.group(1) + new + m.group(3)
    t, n = re.subn(pattern, rep, s, flags=flags)
    if n and t != s:
        open(path, 'w', encoding='utf-8').write(t)
        print('✓', os.path.relpath(path, ROOT), '->', new)
    return bool(n)

for name in ('settings.gradle', 'settings.gradle.kts'):
    p = os.path.join(AND, name)
    bump(p, r'(id\s*\(?\s*["\']com\.android\.application["\']\s*\)?\s*version\s*\(?\s*["\'])([\d.]+)(["\'])', AGP)
    bump(p, r'(id\s*\(?\s*["\']org\.jetbrains\.kotlin\.android["\']\s*\)?\s*version\s*\(?\s*["\'])([\d.]+)(["\'])', KOTLIN)

bump(os.path.join(AND, 'gradle/wrapper/gradle-wrapper.properties'),
     r'(distributionUrl=.*gradle-)([\d.]+)(-(?:all|bin)\.zip)', GRADLE)
print('bump_gradle: تمام')
