#!/bin/sh
# The fonts of fonts/, from the ones of smileyface-feedback-flutter: Latin, as WOFF2. Bricolage Grotesque is the
# headings' bold at the optical size the other platforms draw, Figtree keeps its weights. Needs fonttools and brotli:
#   pip install fonttools brotli
set -eu
cd "$(dirname "$0")/.."
from=../smileyface-feedback-flutter/assets/fonts
unicodes='U+0000-024F,U+1E00-1EFF,U+2000-206F,U+20A0-20CF,U+2100-218F,U+2190-21FF,U+2212,U+2318'

fonttools varLib.instancer "$from/BricolageGrotesque/BricolageGrotesque.ttf" opsz=96 wght=700 wdth=100 \
	--static --quiet -o fonts/bricolage.ttf
pyftsubset fonts/bricolage.ttf --unicodes="$unicodes" --layout-features='*' --flavor=woff2 \
	--output-file=fonts/BricolageGrotesque-Bold.woff2
rm fonts/bricolage.ttf
pyftsubset "$from/Figtree/Figtree.ttf" --unicodes="$unicodes" --layout-features='*' --flavor=woff2 \
	--output-file=fonts/Figtree.woff2
cp "$from/BricolageGrotesque/OFL.txt" fonts/BricolageGrotesque-OFL.txt
cp "$from/Figtree/LICENSE.txt" fonts/Figtree-OFL.txt
