#!/usr/bin/env python3
"""تنظیمات اندروید لازم برای FlashMind را روی پروژه‌ی ساخته‌شده با `flutter create` اعمال می‌کند.
اجرا از ریشه‌ی پروژه:  python3 tool/setup_android.py
"""
import os, re, sys, shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MANIFEST = os.path.join(ROOT, 'android/app/src/main/AndroidManifest.xml')

PERMS = [
    'android.permission.POST_NOTIFICATIONS',
    'android.permission.RECEIVE_BOOT_COMPLETED',
    'android.permission.VIBRATE',
]
RECEIVERS = '''
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
'''

def patch_manifest():
    if not os.path.exists(MANIFEST):
        sys.exit('AndroidManifest.xml پیدا نشد. ابتدا flutter create را اجرا کنید.')
    s = open(MANIFEST, encoding='utf-8').read()
    add = ''.join(f'    <uses-permission android:name="{p}"/>\n' for p in PERMS if p not in s)
    if add:
        s = s.replace('<application', add + '    <application', 1)
    if 'ScheduledNotificationReceiver' not in s:
        s = s.replace('</application>', RECEIVERS + '    </application>', 1)
    s = re.sub(r'android:label="[^"]*"', 'android:label="FlashMind"', s, count=1)
    open(MANIFEST, 'w', encoding='utf-8').write(s)
    print('✓ AndroidManifest.xml')

def patch_gradle():
    kts = os.path.join(ROOT, 'android/app/build.gradle.kts')
    groovy = os.path.join(ROOT, 'android/app/build.gradle')
    if os.path.exists(kts):
        path, is_kts = kts, True
    elif os.path.exists(groovy):
        path, is_kts = groovy, False
    else:
        sys.exit('build.gradle پیدا نشد.')
    s = open(path, encoding='utf-8').read()

    flag = 'isCoreLibraryDesugaringEnabled = true' if is_kts else 'coreLibraryDesugaringEnabled true'
    dep = ('    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")\n' if is_kts
           else "    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'\n")

    if 'oreLibraryDesugaringEnabled' not in s:
        s, n = re.subn(r'(compileOptions\s*\{)', r'\1\n        ' + flag, s, count=1)
        if n == 0:
            sys.exit('بلوک compileOptions پیدا نشد؛ README را برای تنظیم دستی ببینید.')
    if 'desugar_jdk_libs' not in s:
        if re.search(r'^dependencies\s*\{', s, re.M):
            s = re.sub(r'(^dependencies\s*\{)', r'\1\n' + dep.rstrip('\n'), s, count=1, flags=re.M)
        else:
            s += '\ndependencies {\n' + dep + '}\n'
    open(path, 'w', encoding='utf-8').write(s)
    print('✓', os.path.relpath(path, ROOT))

def patch_release_build():
    """خاموش‌کردن R8 برای رلیز: جلوگیری از خرابی اعلان‌های زمان‌بندی‌شده (Gson) در APK نهایی."""
    kts = os.path.join(ROOT, 'android/app/build.gradle.kts')
    groovy = os.path.join(ROOT, 'android/app/build.gradle')
    path, is_kts = (kts, True) if os.path.exists(kts) else (groovy, False)
    s = open(path, encoding='utf-8').read()
    if 'isMinifyEnabled' in s or 'minifyEnabled' in s:
        return
    add = ('\n            isMinifyEnabled = false\n            isShrinkResources = false' if is_kts
           else '\n            minifyEnabled false\n            shrinkResources false')
    s, n = re.subn(r'(buildTypes\s*\{\s*(?:getByName\(\"release\"\)|release)\s*\{)', r'\1' + add, s, count=1)
    if n:
        open(path, 'w', encoding='utf-8').write(s)
        print('✓ release: minify off')

def patch_gradle_properties():
    path = os.path.join(ROOT, 'android/gradle.properties')
    if not os.path.exists(path):
        return
    s = open(path, encoding='utf-8').read()
    if 'suppressUnsupportedCompileSdk' not in s:
        s = s.rstrip('\n') + '\nandroid.suppressUnsupportedCompileSdk=35\n'
        open(path, 'w', encoding='utf-8').write(s)
        print('✓ gradle.properties')

DARK = '#FF080A12'

def patch_resources():
    res = os.path.join(ROOT, 'android/app/src/main/res')
    os.makedirs(os.path.join(res, 'values'), exist_ok=True)
    open(os.path.join(res, 'values/flashmind_colors.xml'), 'w', encoding='utf-8').write(
        '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
        f'    <color name="flashmind_bg">{DARK}</color>\n</resources>\n')
    layer = ('<?xml version="1.0" encoding="utf-8"?>\n'
             '<layer-list xmlns:android="http://schemas.android.com/apk/res/android">\n'
             '    <item android:drawable="@color/flashmind_bg" />\n</layer-list>\n')
    for d in ('drawable', 'drawable-v21'):
        os.makedirs(os.path.join(res, d), exist_ok=True)
        open(os.path.join(res, d, 'launch_background.xml'), 'w', encoding='utf-8').write(layer)
    # آیکون تک‌رنگ سفید برای نوار اعلان (آیکون رنگی اندروید را به مربع خاکستری/سفید تبدیل می‌کرد)
    os.makedirs(os.path.join(res, 'drawable'), exist_ok=True)
    open(os.path.join(res, 'drawable/ic_stat_flashmind.xml'), 'w', encoding='utf-8').write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:width="24dp" android:height="24dp"\n'
        '    android:viewportWidth="24" android:viewportHeight="24">\n'
        '    <path android:fillColor="#FFFFFFFF"\n'
        '        android:pathData="M12,2C12,2 6,8 6,14a6,6 0,0 0,12 0c0,-3 -2,-5 -3,-6 0,2 -1,3 -2,3 0,-3 -1,-6 -1,-9z"/>\n'
        '</vector>\n')
    # صفحهٔ اسپلش تیره (بدون چشمک سفید هنگام باز شدن)
    for v in ('values', 'values-night'):
        f = os.path.join(res, v, 'styles.xml')
        if not os.path.exists(f):
            continue
        t = open(f, encoding='utf-8').read()
        t = t.replace('?android:colorBackground', '@color/flashmind_bg')
        if 'windowSplashScreenBackground' not in t:
            t = re.sub(r'(<style name="LaunchTheme"[^>]*>)',
                       r'\1\n        <item name="android:windowSplashScreenBackground">@color/flashmind_bg</item>',
                       t, count=1)
        open(f, 'w', encoding='utf-8').write(t)
    # آیکون برنامه
    src = os.path.join(ROOT, 'tool/icons/res')
    if os.path.isdir(src):
        for d in os.listdir(src):
            dst = os.path.join(res, d)
            os.makedirs(dst, exist_ok=True)
            for fn in os.listdir(os.path.join(src, d)):
                shutil.copy2(os.path.join(src, d, fn), os.path.join(dst, fn))
        any26 = os.path.join(res, 'mipmap-anydpi-v26')
        os.makedirs(any26, exist_ok=True)
        xml = ('<?xml version="1.0" encoding="utf-8"?>\n'
               '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
               '    <background android:drawable="@mipmap/ic_launcher_background"/>\n'
               '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
               '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>\n'
               '</adaptive-icon>\n')
        open(os.path.join(any26, 'ic_launcher.xml'), 'w', encoding='utf-8').write(xml)
        print('✓ resources + icons')

def remove_default_test():
    t = os.path.join(ROOT, 'test/widget_test.dart')
    if os.path.exists(t):
        os.remove(t)
        print('✓ test/widget_test.dart حذف شد (به MyApp وابسته بود)')

patch_manifest()
patch_gradle()
patch_release_build()
patch_gradle_properties()
patch_resources()
remove_default_test()
print('\nتمام. حالا: flutter pub get && dart run build_runner build --delete-conflicting-outputs')
