"""Draws every BopBop brand asset from one description. Original artwork.

    python tools/branding/generate.py [preview.png]

Needs Pillow, and Chrome or Edge to turn SVG into PNG. Writes the Android icon and
splash drawables, the pictures used in the app, and the Google Play graphics.
"""
import os, subprocess, sys, tempfile
from pathlib import Path
from PIL import Image

REPO = Path(__file__).resolve().parents[2]
RES = REPO / 'android/app/src/main/res'
INK, PURPLE, CORAL, MANGO, MINT, SKY = '#17152B', '#7655E8', '#FF6F70', '#FFC857', '#66D6B2', '#66B8F2'
PAPER, WHITE, SHADE = '#F7F5FC', '#FFFFFF', '#F2B136'


def circle(x, y, r, ry=None):
    ry = ry or r
    return f'M{x - r},{y} a{r},{ry} 0 1,0 {2 * r},0 a{r},{ry} 0 1,0 {-2 * r},0 Z'


# The mascot, Bop, on Android's 108 x 108 icon grid. Everything stays inside the
# 66-wide safe circle, so no launcher shape can cut it. (path, fill, stroke, width)
EYES = [circle(45, 51.5, 3.7, 5.2), circle(63, 51.5, 3.7, 5.2)]
BROWS = ['M38,43.5 Q43.5,37.5 50,41', 'M59,43.5 Q64.5,41.5 70,45.5']
MOUTH = 'M39.5,60 Q54,64.5 68.5,60 Q67.5,75.5 54,75.5 Q40.5,75.5 39.5,60 Z'


def bop(spark):
    rays = [(p, None, spark, 4.6) for p in ('M54,28 L54,24', 'M41,31 L39,27.6', 'M67,31 L69,27.6')]
    return rays + [
        (circle(54, 57, 24), MANGO, None, 0),
        ('M31.2,64.5 A24,24 0 0,0 76.8,64.5 A27,27 0 0,1 31.2,64.5 Z', SHADE, None, 0),
        (circle(37, 58, 3.2, 2.4), CORAL, None, 0), (circle(71, 58, 3.2, 2.4), CORAL, None, 0),
        *[(p, INK, None, 0) for p in EYES],
        (circle(46.2, 49.4, 1.3), WHITE, None, 0), (circle(64.2, 49.4, 1.3), WHITE, None, 0),
        *[(p, None, INK, 3) for p in BROWS],
        (MOUTH, INK, None, 0),
        ('M42.6,61.4 Q54,64.8 65.4,61.4 L64.6,64.6 Q54,67.8 43.4,64.6 Z', WHITE, None, 0),
        ('M45.4,72.6 Q54,66 62.6,72.6 Q59,74.7 54,74.7 Q49,74.7 45.4,72.6 Z', CORAL, None, 0),
    ]


# One colour with the face cut out, for Android's themed icons.
MONO = [(p, None, WHITE, 4.6) for p, _, _, _ in bop(WHITE)[:3]] + [
    (' '.join([circle(54, 57, 24), *EYES, MOUTH]), WHITE, None, 0)]
TILT = -6


def svg(shapes, tilt=TILT):
    out = ''
    for d, fill, stroke, width in shapes:
        line = f' stroke="{stroke}" stroke-width="{width}" stroke-linecap="round"' if stroke else ''
        out += f'<path fill-rule="evenodd" d="{d}" fill="{fill or "none"}"{line}/>'
    return f'<g transform="rotate({tilt} 54 54)">{out}</g>'


def vector(shapes):
    out = '<?xml version="1.0" encoding="utf-8"?>\n<!-- Made by tools/branding/generate.py. -->\n'
    out += ('<vector xmlns:android="http://schemas.android.com/apk/res/android"\n    android:width="108dp"\n'
            '    android:height="108dp"\n    android:viewportWidth="108"\n    android:viewportHeight="108">\n'
            f'    <group android:pivotX="54" android:pivotY="54" android:rotation="{TILT}">\n')
    for d, fill, stroke, width in shapes:
        look = f'android:fillColor="{fill}" android:fillType="evenOdd"' if fill else (
            f'android:strokeColor="{stroke}" android:strokeWidth="{width}" android:strokeLineCap="round"')
        out += f'        <path {look}\n            android:pathData="{d}"/>\n'
    return out + '    </group>\n</vector>\n'


def face(x, y, size=1.0, tilt=0, look=0):
    """The family face: every game character shares Bop's eyes, brows and grin."""
    return f'''<g transform="translate({x} {y}) rotate({tilt}) scale({size})">
      <ellipse cx="-7" cy="-4" rx="2.9" ry="4" fill="{INK}"/><ellipse cx="7" cy="-4" rx="2.9" ry="4" fill="{INK}"/>
      <circle cx="{-6 + look}" cy="-5.6" r="1" fill="#fff"/><circle cx="{8 + look}" cy="-5.6" r="1" fill="#fff"/>
      <g fill="none" stroke="{INK}" stroke-width="2.3" stroke-linecap="round"><path d="M-12,-10.4 Q-8,-15 -3,-12"/><path d="M4,-10.4 Q8,-12 12.4,-8.8"/></g>
      <path d="M-10,3 Q0,6.4 10,3 Q9.4,14 0,14 Q-9.4,14 -10,3Z" fill="{INK}"/>
      <path d="M-7.8,4 Q0,6.6 7.8,4 L7.3,6.4 Q0,8.6 -7.3,6.4Z" fill="#fff"/>
      <path d="M-5.8,12 Q0,7.4 5.8,12 Q3.6,13.4 0,13.4 Q-3.6,13.4 -5.8,12Z" fill="{CORAL}"/></g>'''


def curls(points, r):
    return ''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff" stroke="#C9C2E8" stroke-width="1.4"/>' for x, y in points)


# 96 x 96, transparent. Shown on each game's coloured tile.
GAMES = {
    # A judge in a curly wig, with a gavel.
    'judge_a_lot': f'''{curls([(20, 40), (17, 52), (20, 64), (70, 40), (73, 52), (70, 64)], 8.5)}
      <circle cx="45" cy="53" r="25" fill="{MANGO}"/>{curls([(26, 32), (36, 25), (48, 23), (59, 27), (67, 35)], 9)}{face(45, 56, 1.15)}
      <g transform="translate(74 70) rotate(32)"><rect x="-2.6" y="0" width="5.2" height="21" rx="2.6" fill="{INK}"/>
      <rect x="-13" y="-8" width="26" height="13" rx="3" fill="{PURPLE}"/><rect x="-15.5" y="-9.5" width="6" height="16" rx="2.6" fill="{INK}"/><rect x="9.5" y="-9.5" width="6" height="16" rx="2.6" fill="{INK}"/></g>''',
    # A wonky pencil that is pleased with its mistake.
    'wrongos': f'''<g transform="rotate(14 48 48)"><rect x="29" y="8" width="38" height="13" rx="6" fill="{CORAL}"/><rect x="29" y="17" width="38" height="8" fill="#D9D3F2"/>
      <path d="M29,25 H67 V66 L48,90 L29,66Z" fill="{PURPLE}"/><path d="M29,25 H38 V66 H29Z" fill="#8F73F0"/>
      <path d="M29,66 L38,62 L48,67 L58,62 L67,66 L48,90Z" fill="#FFE9C2"/><path d="M42.6,83.2 L48,90 L53.4,83.2 Q48,80 42.6,83.2Z" fill="{INK}"/>
      <circle cx="48" cy="43" r="16.5" fill="#fff"/>{face(48, 44, .98)}</g>
      <g fill="none" stroke="{INK}" stroke-width="3.6" stroke-linecap="round"><path d="M10,70 l10,10 M20,70 l-10,10"/><path d="M80,22 l8,8 M88,22 l-8,8"/></g>''',
    # Two equal speech bubbles.
    'slang_clash': f'''<g transform="translate(0 -9)"><path d="M12,14 H52 A9,9 0 0 1 61,23 V45 A9,9 0 0 1 52,54 H30 L17,65 L19,54 H12 A9,9 0 0 1 3,45 V23 A9,9 0 0 1 12,14Z" fill="#fff"/>{face(32, 34, .98, -4, .6)}</g>
      <path d="M44,42 H84 A9,9 0 0 1 93,51 V73 A9,9 0 0 1 84,82 H77 L80,93 L66,82 H44 A9,9 0 0 1 35,73 V51 A9,9 0 0 1 44,42Z" fill="{MANGO}" stroke="{SKY}" stroke-width="3.4"/>{face(64, 63, .98, 4, -1.4)}''',
    # A cheeky toaster.
    'roast_a_thing': f'''<g><path d="M30,38 V20 Q30,11 38,11 H58 Q66,11 66,20 V38Z" fill="#E09A3E"/><path d="M34,38 V21 Q34,15 40,15 H56 Q62,15 62,21 V38Z" fill="#FFE2A8"/></g>
      <path d="M22,33 H74 A12,12 0 0 1 86,45 V74 A8,8 0 0 1 78,82 H18 A8,8 0 0 1 10,74 V45 A12,12 0 0 1 22,33Z" fill="{PURPLE}"/>
      <rect x="25" y="33" width="46" height="5" rx="2.5" fill="{INK}"/><rect x="86" y="50" width="7" height="6" rx="3" fill="{INK}"/><rect x="18" y="82" width="12" height="5" rx="2.5" fill="{INK}"/><rect x="66" y="82" width="12" height="5" rx="2.5" fill="{INK}"/>
      <rect x="19" y="42" width="58" height="35" rx="14" fill="#fff"/>{face(48, 59, 1.12)}''',
}
TILES = {'judge_a_lot': CORAL, 'wrongos': MANGO, 'slang_clash': SKY, 'roast_a_thing': MINT}


def picture(size, view, body, height=None, extra=''):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{height or size}" viewBox="{view}" {extra}>{body}</svg>'


def icon(size, radius=0, pad=18):
    """The launcher icon as most launchers crop it: the middle 72 of 108."""
    v = 108 - 2 * pad
    return picture(size, f'{pad} {pad} {v} {v}', f'<rect x="{pad}" y="{pad}" width="{v}" height="{v}" rx="{radius}" fill="{PURPLE}"/>{svg(bop(WHITE))}')


def feature():
    cast = ''.join(f'<g transform="translate({x} {y}) rotate({a} 75 75)"><rect width="150" height="150" rx="36" fill="{TILES[k]}"/>'
                   f'<svg x="13" y="13" width="124" height="124" viewBox="0 0 96 96">{GAMES[k]}</svg></g>'
                   for k, x, y, a in [('judge_a_lot', 664, 84, -5), ('wrongos', 834, 72, 4), ('slang_clash', 672, 262, 4), ('roast_a_thing', 842, 254, -4)])
    return picture(1024, '0 0 1024 500', f'''<rect width="1024" height="500" fill="{PURPLE}"/><circle cx="90" cy="470" r="190" fill="#6A48DE"/><circle cx="1000" cy="10" r="170" fill="#6A48DE"/>
      <svg x="34" y="106" width="250" height="250" viewBox="18 18 72 72">{svg(bop(WHITE))}</svg>{cast}
      <text x="282" y="258" font-family="Segoe UI, Roboto, sans-serif" font-weight="900" font-size="88" fill="#fff" letter-spacing="-2">BopBop</text>
      <text x="286" y="308" font-family="Segoe UI, Roboto, sans-serif" font-weight="600" font-size="31" fill="#fff">Play. Laugh. Repeat.</text>''', height=500)


def preview():
    """How launchers of different shapes and backgrounds show the icon."""
    out, shapes = '', {'circle': 'M54,18 a36,36 0 1,0 .01,0Z', 'square': 'M29,18 H79 A11,11 0 0 1 90,29 V79 A11,11 0 0 1 79,90 H29 A11,11 0 0 1 18,79 V29 A11,11 0 0 1 29,18Z',
                       'squircle': 'M54,18 C82,18 90,26 90,54 C90,82 82,90 54,90 C26,90 18,82 18,54 C18,26 26,18 54,18Z', 'teardrop': 'M54,18 A36,36 0 0 1 90,54 V84 A6,6 0 0 1 84,90 H54 A36,36 0 0 1 54,18Z'}
    for row, back in enumerate(['#FFFFFF', '#101014', '#7655E8', '#3E8E5A', '#F2A65A']):
        out += f'<rect y="{row * 130}" width="900" height="130" fill="{back}"/>'
        for col, (name, d) in enumerate(shapes.items()):
            out += f'<svg x="{15 + col * 125}" y="{row * 130 + 10}" width="110" height="110" viewBox="18 18 72 72"><clipPath id="{name}{row}"><path d="{d}"/></clipPath><g clip-path="url(#{name}{row})"><rect width="108" height="108" fill="{PURPLE}"/>{svg(bop(WHITE))}</g></svg>'
        for col, (tint, base) in enumerate([('#D9E2FF', '#24304F'), ('#24304F', '#D9E2FF')]):
            body = svg(MONO).replace(WHITE, tint)
            out += f'<svg x="{520 + col * 125}" y="{row * 130 + 10}" width="110" height="110" viewBox="18 18 72 72"><circle cx="54" cy="54" r="36" fill="{base}"/>{body}</svg>'
        out += f'<svg x="780" y="{row * 130 + 41}" width="48" height="48" viewBox="18 18 72 72"><circle cx="54" cy="54" r="36" fill="{PURPLE}"/>{svg(bop(WHITE))}</svg>'
    return picture(900, '0 0 900 650', out, height=650)


def main():
    (RES / 'mipmap-anydpi-v26').mkdir(exist_ok=True)
    (RES / 'drawable/ic_launcher_foreground.xml').write_text(vector(bop(WHITE)), 'utf-8', newline='\n')
    (RES / 'drawable/ic_launcher_monochrome.xml').write_text(vector(MONO), 'utf-8', newline='\n')
    (RES / 'drawable/ic_splash.xml').write_text(vector(bop('#8F73F0')), 'utf-8', newline='\n')

    # Draw everything on one sheet, so the browser starts only once.
    jobs = [(RES / f'mipmap-{n}/ic_launcher.png', icon(s, 14), s, s, 'RGBA') for n, s in
            {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items()]
    jobs.append((REPO / 'assets/branding/bop.png', picture(420, '18 18 72 72', svg(bop('#8F73F0'))), 420, 420, 'RGBA'))
    jobs += [(REPO / f'assets/games/{k}.png', picture(288, '0 0 96 96', v), 288, 288, 'RGBA') for k, v in GAMES.items()]
    jobs.append((REPO / 'docs/releases/store-assets/icon-512.png', icon(512), 512, 512, 'RGBA'))
    jobs.append((REPO / 'docs/releases/store-assets/feature-graphic.png', feature(), 1024, 500, 'RGB'))
    if len(sys.argv) > 1:
        jobs.append((Path(sys.argv[1]), preview(), 900, 650, 'RGB'))
    top, html = 0, '<style>body{margin:0}svg{display:block}div{position:absolute;left:0}</style>'
    for _, body, _, height, _ in jobs:
        html += f'<div style="top:{top}px">{body}</div>'
        top += height
    browser = next(p for p in [r'C:\Program Files\Google\Chrome\Application\chrome.exe',
                               r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
                               '/usr/bin/google-chrome', '/usr/bin/chromium'] if os.path.exists(p))
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        page, shot = Path(tmp, 'sheet.html'), Path(tmp, 'sheet.png')
        page.write_text(html, 'utf-8')
        subprocess.run([browser, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--no-first-run', f'--user-data-dir={tmp}/profile',
                        '--default-background-color=00000000', '--force-device-scale-factor=1', f'--window-size=1024,{top}',
                        f'--screenshot={shot}', page.as_uri()], check=True, capture_output=True, timeout=60)
        sheet = Image.open(shot).convert('RGBA')
        assert sheet.height >= top, 'The browser cut the sheet short.'
        top = 0
        for path, _, width, height, mode in jobs:
            path.parent.mkdir(parents=True, exist_ok=True)
            sheet.crop((0, top, width, top + height)).convert(mode).save(path, optimize=True)
            top += height


main()
