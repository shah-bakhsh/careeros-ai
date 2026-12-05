#!/usr/bin/env python3
"""Apply consistent app identity to existing or newly generated Flutter platforms.
Uses only Python standard library; application code remains Dart.
"""
from pathlib import Path
import math, struct, zlib, re, xml.etree.ElementTree as ET
ROOT=Path(__file__).resolve().parents[1]
BG=(18,102,91,255); WHITE=(255,255,255,255); GOLD=(246,200,106,255)
POINTS=[(23,75),(23,58),(43,38),(55,50),(72,33),(72,50),(55,67),(43,55)]
def inside(x,y,points):
    hit=False
    for (a,b),(c,d) in zip(points,points[1:]+points[:1]):
        if (b>y)!=(d>y) and x<(c-a)*(y-b)/(d-b)+a: hit=not hit
    return hit
def png(path,n,masked=False):
    path.parent.mkdir(parents=True,exist_ok=True)
    pixels=bytearray()
    for y in range(n):
        pixels.append(0)
        for x in range(n):
            xx=(x+.5)*100/n; yy=(y+.5)*100/n
            # Legacy icon has a soft rounded background; maskable icon is full bleed.
            dx=max(28-xx,xx-72,0);dy=max(28-yy,yy-72,0)
            color=BG if masked or dx*dx+dy*dy<=28*28 else (0,0,0,0)
            if (xx-72)**2+(yy-23)**2<=81: color=GOLD
            elif inside(xx,yy,POINTS): color=WHITE
            pixels.extend(color)
    def chunk(tag,data):
        return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data)&0xffffffff)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',n,n,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(pixels,9))+chunk(b'IEND',b''))
def write(path,content):
    path.parent.mkdir(parents=True,exist_ok=True);path.write_text(content,encoding='utf-8')
android=ROOT/'android/app/src/main'
if android.exists():
    ns='http://schemas.android.com/apk/res/android';ET.register_namespace('android',ns)
    manifest=android/'AndroidManifest.xml';tree=ET.parse(manifest);app=tree.getroot().find('application')
    app.set('{'+ns+'}label','RochPath');app.set('{'+ns+'}icon','@mipmap/ic_launcher');ET.indent(tree,space='    ');tree.write(manifest,encoding='utf-8',xml_declaration=True)
    res=android/'res'
    for density,size in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:png(res/f'mipmap-{density}'/'ic_launcher.png',size)
    write(res/'drawable/rochpath_foreground.xml','''<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
    <group android:scaleX="0.75" android:scaleY="0.75" android:translateX="16.5" android:translateY="16.5">
    <path android:fillColor="#FFFFFF" android:pathData="M23,75 L23,58 L43,38 L55,50 L72,33 L72,50 L55,67 L43,55 Z"/>
    <path android:fillColor="#F6C86A" android:pathData="M72,14 A9,9 0,1 1,72,32 A9,9 0,1 1,72,14 Z"/>
    </group></vector>''')
    write(res/'values/rochpath_colors.xml','<resources><color name="rochpath_icon_background">#12665B</color></resources>')
    write(res/'mipmap-anydpi-v26/ic_launcher.xml','''<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android"><background android:drawable="@color/rochpath_icon_background"/><foreground android:drawable="@drawable/rochpath_foreground"/></adaptive-icon>''')
web=ROOT/'web'
if web.exists():
    import json
    manifest=web/'manifest.json'
    if manifest.exists():
        data=json.loads(manifest.read_text());data.update(name='RochPath',short_name='RochPath',description='Find your path. Build your future.',background_color='#F4F7F3',theme_color='#12665B');manifest.write_text(json.dumps(data,indent=2)+'\n')
    index=web/'index.html'
    if index.exists():
        data=index.read_text();data=re.sub(r'<title>.*?</title>','<title>RochPath</title>',data,flags=re.S);data=re.sub(r'(<meta name="apple-mobile-web-app-title" content=")[^"]*(")',r'\g<1>RochPath\2',data);data=re.sub(r'(<meta name="description" content=")[^"]*(")',r'\g<1>AI-assisted career discovery and recruitment.\2',data);index.write_text(data)
    png(web/'favicon.png',64)
    for n in (192,512):
        png(web/'icons'/f'Icon-{n}.png',n)
        png(web/'icons'/f'Icon-maskable-{n}.png',n,True)
linux=ROOT/'linux/runner/my_application.cc'
if linux.exists():
    content=linux.read_text()
    content=re.sub(r'(gtk_(?:header_bar_set_title|window_set_title)\([^;]*?,\s*)"[^"]*"(\);)',r'\g<1>"RochPath"\2',content)
    linux.write_text(content)
print('RochPath identity applied to available Android, web and Linux platform files.')
