"""Creates the android/ platform folder (if missing) and patches it:
 - app label "ZPHS Library"
 - applicationId com.zphs.draksharama
 - CAMERA permission
Run from anywhere:  python tool/setup_android.py
"""
import os, re, shutil, subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)


def run(cmd):
    print('>', cmd)
    subprocess.check_call(cmd, shell=True)


if not os.path.isdir('android'):
    tmp = '_scaffold'
    shutil.rmtree(tmp, ignore_errors=True)
    run(f'flutter create --org com.smartlibrary --project-name smart_library --platforms android {tmp}')
    shutil.move(os.path.join(tmp, 'android'), 'android')
    shutil.rmtree(tmp, ignore_errors=True)

manifest = os.path.join('android', 'app', 'src', 'main', 'AndroidManifest.xml')
with open(manifest, encoding='utf-8') as f:
    m = f.read()
m = re.sub(r'android:label="[^"]*"', 'android:label="ZPHS Library"', m, count=1)
if 'android.permission.CAMERA' not in m:
    m = m.replace(
        '<application',
        '<uses-permission android:name="android.permission.CAMERA"/>\n'
        '    <uses-feature android:name="android.hardware.camera" android:required="false"/>\n'
        '    <application', 1)
with open(manifest, 'w', encoding='utf-8') as f:
    f.write(m)

for name in ('build.gradle', 'build.gradle.kts'):
    p = os.path.join('android', 'app', name)
    if os.path.exists(p):
        with open(p, encoding='utf-8') as f:
            g = f.read()
        g = re.sub(r'applicationId\s*=?\s*"[^"]*"', 'applicationId = "com.zphs.draksharama"', g, count=1)
        with open(p, 'w', encoding='utf-8') as f:
            f.write(g)

print('Android folder ready.')
