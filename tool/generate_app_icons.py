"""Generate matching iOS and Android launcher assets. Requires Pillow."""
from pathlib import Path
import json
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SIZE = 1024
# Keep the complete mark within Android's adaptive icon safe area.
PATH = 'M 568,286 L 682,264 L 682,362 L 602,378 L 602,624 C 602,688 553,728 495,728 C 440,728 405,697 405,653 C 405,601 451,563 509,563 C 531,563 551,568 568,577 Z'
# Render the same cubic curves as the vector master at high resolution.
def cubic(a, b, c, d, steps=64):
    return [((1-t)**3*a[0]+3*(1-t)**2*t*b[0]+3*(1-t)*t*t*c[0]+t**3*d[0],
             (1-t)**3*a[1]+3*(1-t)**2*t*b[1]+3*(1-t)*t*t*c[1]+t**3*d[1])
            for t in [i/steps for i in range(1,steps+1)]]

points = [(568,286),(682,264),(682,362),(602,378),(602,624)]
for a,b,c,d in [((602,624),(602,688),(553,728),(495,728)),
                 ((495,728),(440,728),(405,697),(405,653)),
                 ((405,653),(405,601),(451,563),(509,563)),
                 ((509,563),(531,563),(551,568),(568,577))]:
    points.extend(cubic(a,b,c,d))
# Center the mark optically.
points = [(x-32,y+16) for x,y in points]
mark = Image.new('L', (SIZE*2,SIZE*2), 0)
ImageDraw.Draw(mark).polygon([(x*2,y*2) for x,y in points], fill=255)
mark = mark.resize((SIZE,SIZE), Image.Resampling.LANCZOS)
base = Image.new('RGB',(SIZE,SIZE))
a,b = (120,76,235),(224,77,153)
pixels = []
for y in range(SIZE):
    for x in range(SIZE):
        t = (x+y)/(2*(SIZE-1))
        pixels.append(tuple(round(a[i]*(1-t)+b[i]*t) for i in range(3)))
base.putdata(pixels)
base.paste((255,255,255),(0,0,SIZE,SIZE),mark)
branding = ROOT/'assets/branding'
base.save(branding/'app-icon.png')
(branding/'app-icon.svg').write_text(f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
<defs><linearGradient id="background" x2="1" y2="1"><stop stop-color="#784CEB"/><stop offset="1" stop-color="#E04D99"/></linearGradient></defs>
<path fill="url(#background)" d="M0 0H1024V1024H0Z"/>
<path fill="white" transform="translate(-32 16)" d="{PATH}"/>
</svg>''')
ios = ROOT/'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for entry in json.loads((ios/'Contents.json').read_text())['images']:
    size = round(float(entry['size'].split('x')[0])*float(entry['scale'][:-1]))
    base.resize((size,size),Image.Resampling.LANCZOS).save(ios/entry['filename'])
res = ROOT/'android/app/src/main/res'
for density,size in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    target=res/f'mipmap-{density}'
    target.mkdir(exist_ok=True)
    base.resize((size,size),Image.Resampling.LANCZOS).save(target/'ic_launcher.png')
drawable=res/'drawable'
(drawable/'ic_launcher_background.xml').write_text('''<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle"><gradient android:startColor="#784CEB" android:endColor="#E04D99" android:angle="315"/></shape>''')
(drawable/'ic_launcher_foreground.xml').write_text(f'''<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="1024" android:viewportHeight="1024"><group android:translateX="-32" android:translateY="16"><path android:fillColor="#FFFFFFFF" android:pathData="{PATH}"/></group></vector>''')
for version in ['v26','v33']:
    target=res/f'mipmap-anydpi-{version}'
    target.mkdir(exist_ok=True)
    mono='<monochrome android:drawable="@drawable/ic_launcher_foreground"/>' if version=='v33' else ''
    (target/'ic_launcher.xml').write_text(f'''<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android"><background android:drawable="@drawable/ic_launcher_background"/><foreground android:drawable="@drawable/ic_launcher_foreground"/>{mono}</adaptive-icon>''')
print('Generated iOS icons, Android density/adaptive/themed icons, and shared PNG/SVG masters.')
