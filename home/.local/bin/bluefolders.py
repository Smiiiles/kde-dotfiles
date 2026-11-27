import colorsys, configparser, os, re, shutil, sys

SRC = sys.argv[1] if len(sys.argv) > 1 else "/usr/share/icons/Papirus"
DST = sys.argv[2] if len(sys.argv) > 2 else os.path.expanduser("~/.local/share/icons/Papirus-Dark-Blue")
TARGET = "#0066d3"
REFERENCE = "#5294e2"
COLORS = "adwaita|black|blue|bluegrey|breeze|brown|carmine|cyan|darkcyan|deeporange|green|grey|indigo|magenta|nordic|orange|palebrown|paleorange|pink|red|teal|violet|white|yaru|yellow"
PAT = re.compile(r"^(folder|user|network)-(" + COLORS + r")(-.*)?\.svg$")
NAME_OK = re.compile(r"^(folder.*|user-.*|network-workgroup.*|inode-directory.*)\.svg$")


def hls(hexcode):
    h = hexcode.lstrip("#")
    if len(h) == 3:
        h = "".join(c * 2 for c in h)
    return colorsys.rgb_to_hls(*(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)))


TH, TL, TS = hls(TARGET)
RH, RL, RS = hls(REFERENCE)


def recolor(m):
    hh, l, s = hls(m.group(0))
    if 0.52 <= hh <= 0.67 and s > 0.25 and 0.12 < l < 0.9:
        nh = (hh + (TH - RH)) % 1.0
        nl = max(0.0, min(1.0, l * TL / RL))
        ns = max(0.0, min(1.0, s * TS / RS))
        r, g, b = colorsys.hls_to_rgb(nh, nl, ns)
        return "#%02x%02x%02x" % tuple(round(v * 255) for v in (r, g, b))
    return m.group(0)


if os.path.isdir(DST):
    shutil.rmtree(DST)
made_dirs = set()
count = 0
for root, dirs, files in os.walk(SRC, followlinks=True):
    rel = os.path.relpath(root, SRC)
    if not (rel.endswith("/places") or rel.endswith("/mimetypes")):
        continue
    for name in files:
        path = os.path.join(root, name)
        if not os.path.islink(path) or not NAME_OK.match(name):
            continue
        real = os.path.realpath(path)
        m = PAT.match(os.path.basename(real))
        if not m:
            continue
        color = m.group(2)
        blue = os.path.join(os.path.dirname(real), os.path.basename(real).replace("-" + color, "-blue", 1))
        if not os.path.isfile(blue):
            continue
        svg = open(blue, encoding="utf-8").read()
        svg = re.sub(r"#(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b", recolor, svg)
        out_dir = os.path.join(DST, rel)
        os.makedirs(out_dir, exist_ok=True)
        open(os.path.join(out_dir, name), "w", encoding="utf-8").write(svg)
        made_dirs.add(rel)
        count += 1

base = configparser.ConfigParser(interpolation=None, strict=False)
base.optionxform = str
base.read(os.path.join(SRC, "index.theme"))
lines = ["[Icon Theme]", "Name=Papirus-Dark-Blue", "Comment=Papirus-Dark with " + TARGET + " folders", "Inherits=Papirus-Dark,breeze-dark,hicolor",
         "Directories=" + ",".join(sorted(made_dirs)), ""]
for d in sorted(made_dirs):
    lines.append("[%s]" % d)
    if base.has_section(d):
        for k, v in base.items(d):
            lines.append("%s=%s" % (k, v))
    else:
        size = re.match(r"(\d+)", d)
        lines += ["Size=%s" % (size.group(1) if size else "48"), "Context=Places", "Type=Fixed"]
    lines.append("")
os.makedirs(DST, exist_ok=True)
open(os.path.join(DST, "index.theme"), "w").write("\n".join(lines))
print("folder icons written:", count, "in", len(made_dirs), "folders, main color", TARGET)
