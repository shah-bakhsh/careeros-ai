#!/usr/bin/env python3
"""Generate Flutter platform scaffolding without overwriting application source."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1]
flutter = shutil.which('flutter')
if not flutter:
    raise SystemExit('Install Flutter and add it to PATH before running this script.')
platforms = ['android', 'linux', 'web']
with tempfile.TemporaryDirectory() as tmp:
    generated = Path(tmp) / 'careeros_ai'
    subprocess.run([flutter, 'create', '--no-pub', '--platforms='+','.join(platforms), '--org', 'io.careeros', '--project-name', 'careeros_ai', str(generated)], check=True)
    for platform in platforms:
        target = root / platform
        if not target.exists():
            shutil.copytree(generated / platform, target)
    if not (root / '.metadata').exists():
        shutil.copy2(generated / '.metadata', root / '.metadata')
manifest = root / 'android/app/src/main/AndroidManifest.xml'
ns = 'http://schemas.android.com/apk/res/android'
ET.register_namespace('android', ns)
a = lambda k: '{'+ns+'}'+k
xml = ET.parse(manifest)
node = xml.getroot()
if not any(x.get(a('name')) == 'android.permission.INTERNET' for x in node.findall('uses-permission')):
    node.insert(0, ET.Element('uses-permission', {a('name'):'android.permission.INTERNET'}))
app = node.find('application')
app.set(a('label'),'RochPath')
activity = app.find('activity')
if not any(d.get(a('scheme')) == 'io.careeros.app' for f in activity.findall('intent-filter') for d in f.findall('data')):
    f = ET.SubElement(activity,'intent-filter')
    ET.SubElement(f,'action',{a('name'):'android.intent.action.VIEW'})
    for cat in ('DEFAULT','BROWSABLE'):
        ET.SubElement(f,'category',{a('name'):'android.intent.category.'+cat})
    ET.SubElement(f,'data',{a('scheme'):'io.careeros.app',a('host'):'login-callback'})
if not any(m.get(a('name'))=='flutter_deeplinking_enabled' for m in activity.findall('meta-data')):
    ET.SubElement(activity,'meta-data',{a('name'):'flutter_deeplinking_enabled',a('value'):'false'})
ET.indent(xml,space='    ')
xml.write(manifest,encoding='utf-8',xml_declaration=True)
subprocess.run([__import__('sys').executable,str(root/'scripts/apply_brand.py')],cwd=root,check=True)
subprocess.run([flutter,'pub','get'],cwd=root,check=True)
print('Platform scaffolding and dependency resolution complete. Run flutter analyze and flutter test next.')
