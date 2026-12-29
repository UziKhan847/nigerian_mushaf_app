"""Makes fonts/N8_5_ink.ttf from fonts/N8_5.ttf: letter parts drawn in fixed
black take the text's own colour, so they show on a dark background.
    python3 tool/ink_font.py [website's public/fonts folder]"""
import sys
from fontTools.ttLib import TTFont

font = TTFont('fonts/N8_5.ttf')
for layers in font['COLR'].ColorLayers.values():
    for layer in layers:
        if layer.colorID == 0:  # black, in its palette
            layer.colorID = 0xFFFF  # the text's colour
font.save('fonts/N8_5_ink.ttf')
if len(sys.argv) > 1:
    font.flavor = 'woff2'
    font.save(sys.argv[1] + '/N8_5.woff2')
