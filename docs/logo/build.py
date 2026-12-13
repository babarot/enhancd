"""Build the animated logo of enhancd as one SVG.

"enhanced cd" is typed, the cursor turns into the "/" of "enhan/cd" as the
letters "ced " shrink into it, then the "/" and the green of "cd" fly toward
the viewer and fade, leaving "enhancd". The letters are the outlines of
Fira Code SemiBold, so the SVG needs no font. The colors follow prefers-color-scheme, with the text colors of
GitHub.

Usage: python3 build.py FONT.ttf OUT.svg (mise run logo does it all)
"""
import math
import sys

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

FONT, OUT = sys.argv[1], sys.argv[2]

# Timeline (ms)
T_TYPE, HOLD1, MORPH1, HOLD2, MORPH2, HOLD3, FADE = 1100, 900, 750, 1000, 800, 2600, 400
PRE = T_TYPE
T1 = PRE + HOLD1
T2 = T1 + MORPH1
T3 = T2 + HOLD2
T4 = T3 + MORPH2
T5 = T4 + HOLD3
TOTAL = T5 + FADE

WORDS = ["enhanced cd", "enhan/cd", "enhancd"]
N = len(WORDS[0])
BAR_W, BAR_H = 130, 920          # the cursor
BAR_CY = -320                    # its center, from the baseline (y down)
GAP = 220                        # between the text and the cursor
SCALE_ORIGIN_Y = -260            # the letters shrink and grow around here
FLY = 2.4                        # how big the flying glyphs get
BLUR = 110                       # how blurred they get, in font units

EASE = "cubic-bezier(.4,0,.2,1)"
EASE_OUT = "cubic-bezier(.2,.6,.3,1)"


def bezier(x1, y1, x2, y2):
    def b(a, c, t):
        return 3 * a * t * (1 - t) ** 2 + 3 * c * t * t * (1 - t) + t ** 3

    def f(x):
        if x <= 0:
            return 0.0
        if x >= 1:
            return 1.0
        lo, hi, t = 0.0, 1.0, x
        for _ in range(40):
            t = (lo + hi) / 2
            if b(x1, x2, t) < x:
                lo = t
            else:
                hi = t
        return b(y1, y2, t)
    return f


ease = bezier(.4, 0, .2, 1)


def smooth(a, b, x):
    u = min(1.0, max(0.0, (x - a) / (b - a)))
    return u * u * (3 - 2 * u)


def lerp(a, b, p):
    return a + (b - a) * p


# --- glyph outlines -------------------------------------------------------

font = TTFont(FONT)
cmap = font.getBestCmap()
glyphs = font.getGlyphSet()
# Everything below is in units of a 1000-unit em, whatever the font uses
UNIT = 1000 / font["head"].unitsPerEm
ADV = glyphs[cmap[ord("e")]].width * UNIT   # advance of every glyph (monospace)


def outline(ch):
    pen = SVGPathPen(glyphs, ntos=lambda v: f"{v:.1f}".rstrip("0").rstrip("."))
    glyphs[cmap[ord(ch)]].draw(TransformPen(pen, (UNIT, 0, 0, -UNIT, 0, 0)))
    return pen.getCommands()


def slash_shape():
    """Center, length along its axis, thickness and angle of the ink of "/"."""
    from fontTools.pens.recordingPen import RecordingPen
    rec = RecordingPen()
    glyphs[cmap[ord("/")]].draw(rec)
    pts = [(x * UNIT, -y * UNIT) for _, args in rec.value for (x, y) in args]
    # The angle at which the ink is thinnest across is the angle of the stroke
    # (ends of any shape: cut flat, rounded or pointed)
    best = None
    for i in range(0, 4501):
        a = math.radians(i / 100)
        ca, sa = math.cos(a), math.sin(a)
        across = [x * ca + y * sa for x, y in pts]      # perpendicular to the stroke
        along = [-x * sa + y * ca for x, y in pts]      # along the stroke
        w = max(across) - min(across)
        if best is None or w < best[0]:
            best = (w, a, across, along)
    w, a, across, along = best
    u, v = (max(across) + min(across)) / 2, (max(along) + min(along)) / 2
    return {
        "cx": u * math.cos(a) - v * math.sin(a),
        "cy": u * math.sin(a) + v * math.cos(a),
        "h": max(along) - min(along),
        "w": w,
        "r": math.degrees(a),
    }


SH = slash_shape()


def X(state, idx):
    return idx * ADV - len(WORDS[state]) * ADV / 2


def typed_at(k):
    return PRE * (k + 1) / N


# --- keyframes ------------------------------------------------------------

class Track:
    """Frames of one element: (time, css properties, easing to the next)."""

    def __init__(self, name):
        self.name = name
        self.frames = []

    def add(self, t, props, easing="linear"):
        self.frames.append((t, props, easing))

    def css(self):
        out = [f"@keyframes {self.name} {{"]
        last = None
        for t, props, easing in sorted(self.frames, key=lambda f: f[0]):
            pct = round(min(TOTAL, max(0, t)) / TOTAL * 100, 3)
            if pct == last:
                pct = round(pct + 0.001, 3)
            last = pct
            body = ";".join(f"{k}:{v}" for k, v in props.items())
            out.append(f"{pct}%{{{body};animation-timing-function:{easing}}}")
        out.append("}")
        return "".join(out)


def num(v):
    return f"{v:.2f}".rstrip("0").rstrip(".")


def letter_tf(x, s=1.0):
    if s == 1.0:
        return f"translate({num(x)}px,0px)"
    return (f"translate({num(x + ADV / 2)}px,{num(SCALE_ORIGIN_Y)}px) scale({num(s)}) "
            f"translate({num(-ADV / 2)}px,{num(-SCALE_ORIGIN_Y)}px)")


def appear(track, t, x):
    """Hidden until the letter is typed at t."""
    track.add(0, {"opacity": 0, "transform": letter_tf(x)}, "step-end")
    track.add(t, {"opacity": 1, "transform": letter_tf(x)})


def fade_out(track, transform):
    track.add(T5, {"opacity": 1, "transform": transform})
    track.add(TOTAL, {"opacity": 0, "transform": transform})


elements = []   # (track, svg element)

# e n h a n: typed, then follow the word
for k, ch in enumerate("enhan"):
    tr = Track(f"l{k}")
    appear(tr, typed_at(k), X(0, k))
    tr.add(T1, {"opacity": 1, "transform": letter_tf(X(0, k))}, EASE)
    tr.add(T2, {"opacity": 1, "transform": letter_tf(X(1, k))})
    tr.add(T3, {"opacity": 1, "transform": letter_tf(X(1, k))}, EASE)
    tr.add(T4, {"opacity": 1, "transform": letter_tf(X(2, k))})
    fade_out(tr, letter_tf(X(2, k)))
    elements.append((tr, f'<path class="fg" d="{outline(ch)}"/>'))

# c e d and the space: typed, then shrink into the slash
for k, ch in zip(range(5, 9), "ced "):
    if ch == " ":
        continue
    tr = Track(f"l{k}")
    appear(tr, typed_at(k), X(0, k))
    tr.add(T1, {"opacity": 1, "transform": letter_tf(X(0, k))}, EASE)
    tr.add(T2, {"opacity": 0, "transform": letter_tf(X(1, 5), .2)})
    tr.add(TOTAL, {"opacity": 0, "transform": letter_tf(X(1, 5), .2)})
    elements.append((tr, f'<path class="fg" d="{outline(ch)}"/>'))

# c d: green until the slash goes; then the green copy flies off and the
# copy in the text color, under it, stays
for j, ch in enumerate("cd"):
    k0, k1, k2 = 9 + j, 6 + j, 5 + j
    x0, x1, x2 = X(0, k0), X(1, k1), X(2, k2)
    green = Track(f"g{j}")
    appear(green, typed_at(k0), x0)
    green.add(T1, {"opacity": 1, "transform": letter_tf(x0)}, EASE)
    green.add(T2, {"opacity": 1, "transform": letter_tf(x1)})
    green.add(T3, {"opacity": 1, "transform": letter_tf(x1)}, EASE_OUT)
    flown = {"opacity": 0, "transform": letter_tf(lerp(x1, x2, .8), FLY)}
    green.add(T3 + MORPH2 * .8, flown)
    green.add(TOTAL, flown)
    elements.append((green, f'<path class="accent" filter="url(#fly)" d="{outline(ch)}"/>'))

    plain = Track(f"p{j}")
    plain.add(0, {"opacity": 0, "transform": letter_tf(x1)}, "step-end")
    plain.add(T3, {"opacity": 1, "transform": letter_tf(x1)}, EASE)
    plain.add(T4, {"opacity": 1, "transform": letter_tf(x2)})
    fade_out(plain, letter_tf(x2))
    elements.append((plain, f'<path class="fg" d="{outline(ch)}"/>'))


# The cursor, and the "/" glyph that takes over from it on the way
def cursor_at(left):
    return {"x": left + BAR_W / 2, "y": BAR_CY, "r": 0.0, "w": BAR_W, "h": BAR_H}


C0 = cursor_at(len(WORDS[0]) * ADV / 2 + GAP)
CS = {"x": X(1, 5) + SH["cx"], "y": SH["cy"], "r": SH["r"], "w": SH["w"], "h": SH["h"]}


def geo(a, b, p):
    return {k: lerp(a[k], b[k], p) for k in a}


def bar_tf(g):
    return (f"translate({num(g['x'])}px,{num(g['y'])}px) rotate({num(g['r'])}deg) "
            f"scale({num(g['w'])},{num(g['h'])})")


def glyph_tf(g, s=1.0):
    return (f"translate({num(g['x'])}px,{num(g['y'])}px) rotate({num(g['r'])}deg) "
            f"scale({g['w'] / SH['w'] * s:.4f},{g['h'] / SH['h'] * s:.4f}) rotate({num(-SH['r'])}deg) "
            f"translate({num(-SH['cx'])}px,{num(-SH['cy'])}px)")


bar = Track("bar")
for i in range(N + 1):
    left = X(0, 0) + i * ADV + GAP
    bar.add(PRE * i / N, {"opacity": 1, "transform": bar_tf(cursor_at(left))}, "step-end")
# blink while waiting
bar.add(PRE + 500, {"opacity": 0, "transform": bar_tf(C0)}, "step-end")
slash = Track("slash")
slash.add(0, {"opacity": 0, "transform": glyph_tf(C0)}, "step-end")
# the move, sampled at 60 fps: both follow the same path and hand over halfway
steps = round(MORPH1 / (1000 / 60))
for i in range(steps + 1):
    u = i / steps
    t = T1 + MORPH1 * u
    g = geo(C0, CS, ease(u))
    sw = smooth(.35, .65, u)
    bar.add(t, {"opacity": round(1 - sw, 3), "transform": bar_tf(g)})
    slash.add(t, {"opacity": round(sw, 3), "transform": glyph_tf(g)})
bar.add(TOTAL, {"opacity": 0, "transform": bar_tf(CS)})
slash.add(T3, {"opacity": 1, "transform": glyph_tf(CS)}, EASE_OUT)
gone = {"opacity": 0, "transform": glyph_tf(CS, FLY)}
slash.add(T3 + MORPH2 * .8, gone)
slash.add(TOTAL, gone)
elements.append((bar, '<rect class="fill" x="-.5" y="-.5" width="1" height="1"/>'))
elements.append((slash, f'<path class="fill" filter="url(#fly)" d="{outline("/")}"/>'))

# --- the SVG --------------------------------------------------------------

VIEW = (-3900, -1700, 7800, 2700)
css = [
    ":root{--fg:#1f2328;--accent:#1a7f37}",
    "@media (prefers-color-scheme:dark){:root{--fg:#e6edf3;--accent:#7ee787}}",
    ".fg,.fill{fill:var(--fg)}.accent{fill:var(--accent)}",
    f"g{{animation-duration:{TOTAL}ms;animation-iteration-count:infinite;animation-fill-mode:both}}",
]
body = []
for tr, el in elements:
    css.append(tr.css())
    css.append(f"#{tr.name}{{animation-name:{tr.name}}}")
    body.append(f'<g id="{tr.name}">{el}</g>')

# The blur of the flying glyphs. A CSS blur() is cut at a box around the
# element, so this is an SVG filter over the whole view, its strength
# animated in step with the CSS animations (both start when the SVG loads).
k3, k4 = T3 / TOTAL, (T3 + MORPH2 * .8) / TOTAL
fly = (
    f'<defs><filter id="fly" filterUnits="userSpaceOnUse" x="{VIEW[0] * 3}" y="{VIEW[1] * 3}" '
    f'width="{VIEW[2] * 3}" height="{VIEW[3] * 3}">'
    f'<feGaussianBlur stdDeviation="0">'
    f'<animate attributeName="stdDeviation" dur="{TOTAL}ms" repeatCount="indefinite" calcMode="spline" '
    f'keyTimes="0;{k3:.4f};{k4:.4f};1" values="0;0;{BLUR};{BLUR}" '
    f'keySplines="0 0 1 1;.2 .6 .3 1;0 0 1 1"/>'
    f'</feGaussianBlur></filter></defs>'
)
svg = (
    f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{" ".join(map(str, VIEW))}" '
    f'role="img" aria-label="enhancd">'
    f'<title>enhancd</title>'
    f'<style>{"".join(css)}</style>'
    + fly
    + "".join(body)
    + "</svg>\n"
)
with open(OUT, "w") as f:
    f.write(svg)
print(f"{OUT}: {len(svg.encode())} bytes; slash {SH}")
