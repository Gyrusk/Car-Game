# -*- coding: utf-8 -*-
"""Generates sign atlases for the Indian open world (PIL + HarfBuzz shaping via Nirmala UI).
Outputs: assets/world/signs_atlas.png, road_signs.png, hoardings.png
"""
import os, math, random
import uharfbuzz as hb, freetype as ft
from PIL import Image, ImageDraw, ImageFilter, ImageFont

FONT_PATH = r'C:\Windows\Fonts\Nirmala.ttc'
_fonts = {}

def get_font(idx):
    if idx not in _fonts:
        data = open(FONT_PATH, 'rb').read()
        face = hb.Face(hb.Blob(data), idx)
        hbfont = hb.Font(face)
        ftface = ft.Face(FONT_PATH, idx)
        _fonts[idx] = (hbfont, ftface)
    return _fonts[idx]

# face indices in Nirmala.ttc: 0 Regular, 1 Bold, 2 Semilight, 3 Text Regular, 4 Text Bold
BOLD, REG, SEMI = 1, 0, 2

def shape_text(text, size, idx):
    hbfont, ftface = get_font(idx)
    hbfont.scale = (size * 64, size * 64)
    ftface.set_pixel_sizes(0, size)
    buf = hb.Buffer()
    buf.add_str(text)
    buf.guess_segment_properties()
    hb.shape(hbfont, buf, {"kern": True, "liga": True})
    return buf.glyph_infos, buf.glyph_positions

def text_width(text, size, idx):
    infos, poss = shape_text(text, size, idx)
    return sum(p.x_advance for p in poss) / 64.0

def draw_text(img, text, x, y, size, color, idx=BOLD, anchor='l', max_w=None, alpha=255):
    """Draw shaped text; y is top of line box. Returns (width, height)."""
    if max_w is not None and size > 6:
        w = text_width(text, size, idx)
        if w > max_w:
            size = max(6, int(size * max_w / w))
    infos, poss = shape_text(text, size, idx)
    total_w = sum(p.x_advance for p in poss) / 64.0
    if anchor == 'c':
        cx = x - total_w / 2.0
    elif anchor == 'r':
        cx = x - total_w
    else:
        cx = x
    _, ftface = get_font(idx)
    height = int(size * 1.24)
    col = color if len(color) == 4 else (color[0], color[1], color[2], alpha)
    # render text onto a temp RGBA layer for clean alpha compositing
    layer = Image.new('RGBA', img.size, (0, 0, 0, 0))
    px_cursor = cx
    for info, pos in zip(infos, poss):
        ftface.load_glyph(info.codepoint, ft.FT_LOAD_RENDER)
        g = ftface.glyph
        bm = g.bitmap
        if bm.width and bm.rows:
            im = Image.frombytes('L', (bm.width, bm.rows), bytes(bm.buffer))
            gx = int(round(px_cursor + pos.x_offset / 64.0 + g.bitmap_left))
            gy = int(round(y + size * 0.98 - g.bitmap_top + pos.y_offset / 64.0))
            mask = im.point(lambda v: int(v * col[3] / 255))
            layer.paste(Image.new('RGBA', im.size, (col[0], col[1], col[2], 255)), (gx, gy), mask)
        px_cursor += pos.x_advance / 64.0
    img.alpha_composite(layer)
    return total_w, height

def hexc(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

def vgrad(w, h, c0, c1):
    img = Image.new('RGBA', (w, h), c0)
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(c0[k] + (c1[k] - c0[k]) * t) for k in range(4))
        d.line([(0, y), (w, y)], fill=c)
    return img

# ------------------------------------------------------------------ shop signs
# (English, Kannada/Hindi, bg, fg, style)
SHOPS = [
    ("Udupi Tiffins", "ಉಡುಪಿ ಉಪಹಾರ", "b71c1c", "fff3c4", 0),
    ("Hotel Annapurna", "ಹೋಟೆಲ್ ಅನ್ನಪೂರ್ಣ • Pure Veg", "f9a825", "7f1010", 1),
    ("Sri Krishna Bakery", "ಶ್ರೀ ಕೃಷ್ಣ ಬೇಕರಿ", "4a148c", "ffe082", 0),
    ("Metro Medicals", "ಮೆಟ್ರೋ ಮೆಡಿಕಲ್ಸ್ • 24 Hrs", "f5f5ee", "0d47a1", 1),
    ("Nandini Milk Booth", "ನಂದಿನಿ ಹಾಲು ಬೂತ್", "1565c0", "ffffff", 2),
    ("Chai Corner", "ಚಹಾ ಕಾರ್ನರ್", "e65100", "fff8e1", 0),
    ("Kaveri Silks", "ಕಾವೇರಿ ಸಿಲ್ಕ್ಸ್", "6a1b1a", "ffd54f", 1),
    ("Fresh Mandi", "ತಾಜಾ ತರಕಾರಿ ಮಾರುಕಟ್ಟೆ", "1b5e20", "ffffff", 0),
    ("Ravi Mobiles", "ರವಿ ಮೊಬೈಲ್ಸ್", "0d47a1", "ffeb3b", 0),
    ("Bengaluru Bakery", "ಬೆಂಗಳೂರು ಬೇಕರಿ", "5d4037", "ffe0b2", 1),
    ("India Post", "ಭಾರತೀಯ ಅಂಚೆ", "c62828", "ffffff", 2),
    ("Karnataka Bank", "ಕರ್ನಾಟಕ ಬ್ಯಾಂಕ್", "1a237e", "ffd54f", 1),
    ("Lakshmi Stores", "ಲಕ್ಷ್ಮಿ ಸ್ಟೋರ್ಸ್", "2e7d32", "fff9c4", 0),
    ("Sri Ganesh Bhandar", "श्री गणेश भंडार", "ff8f00", "4e2600", 1),
    ("Kiran Medical", "किरण मेडिकल स्टोर्स", "f5f5f0", "b71c1c", 2),
    ("Sharma Pan Bhandar", "शर्मा पान भंडार", "1b5e20", "ffffff", 0),
    ("Agarwal Sweets", "अग्रवाल मिष्ठान भंडार", "ffd54f", "8e0000", 1),
    ("Gupta General Store", "गुप्ता जनरल स्टोर", "1565c0", "ffffff", 0),
    ("Sri Sai Tyres", "ಶ್ರೀ ಸಾಯಿ ಟೈರ್ಸ್", "212121", "ffc107", 1),
    ("Ganesh Auto Parts", "ಗಣೇಶ್ ಆಟೋ ಪಾರ್ಟ್ಸ್", "b71c1c", "ffffff", 2),
    ("Sai Baba Hair Cutting", "ಸಾಯಿ ಬಾಬಾ ಸಲೂನ್", "00695c", "ffffff", 0),
    ("A1 Chats & Juices", "ಎ1 ಚಾಟ್ಸ್ ಮತ್ತು ಜ್ಯೂಸ್", "d84315", "fff176", 1),
    ("Royal Function Hall", "ರಾಯಲ್ ಫಂಕ್ಷನ್ ಹಾಲ್", "4a148c", "ffd54f", 0),
    ("Vijaya Textiles", "ವಿಜಯಾ ಟೆಕ್ಸ್ಟೈಲ್ಸ್", "283593", "ffffff", 2),
    ("Deepa Tailors", "ದೀಪಾ ಟೈಲರ್ಸ್", "ad1457", "ffe082", 1),
    ("Mysuru Mallige Hotel", "ಮೈಸೂರು ಮಲ್ಲಿಗೆ ಹೋಟೆಲ್", "33691e", "fff9c4", 0),
    ("Namma Filter Coffee", "ನಮ್ಮ ಫಿಲ್ಟರ್ ಕಾಫಿ", "4e342e", "ffcc80", 1),
    ("Cool Drinks & Ice Cream", "ಕೂಲ್ ಡ್ರಿಂಕ್ಸ್ ಐಸ್ ಕ್ರೀಮ್", "0277bd", "ffffff", 0),
    ("Sri Venkateshwara Sweets", "ಶ್ರೀ ವೆಂಕಟೇಶ್ವರ ಸ್ವೀಟ್ಸ್", "ffb300", "6d1b00", 1),
    ("Pancharatna Silks", "ಪಂಚರತ್ನ ಸಿಲ್ಕ್ಸ್", "880e4f", "ffd54f", 0),
    ("Raju Cycle Mart", "ರಾಜು ಸೈಕಲ್ ಮಾರ್ಟ್", "37474f", "80deea", 1),
    ("Sneha Ladies Tailors", "ಸ್ನೇಹಾ ಲೇಡೀಸ್ ಟೈಲರ್ಸ್", "6a1b9a", "ffffff", 0),
    ("Bruhat Cafe", "ಬೃಹತ್ ಕೆಫೆ", "3e2723", "ffcc80", 1),
    ("Sagar Ratna Veg", "ಸಾಗರ್ ರತ್ನಾ ವೆಜ್", "1b5e20", "ffeb3b", 0),
    ("Athithi Veg Restaurant", "ಅತಿಥಿ ವೆಜ್ ರೆಸ್ಟೋರೆಂಟ್", "bf360c", "ffffff", 1),
    ("Shivaji Military Hotel", "ಶಿವಾಜಿ ಮಿಲಿಟರಿ ಹೋಟೆಲ್", "8e0000", "ffe082", 2),
    ("MTR Style Dosa Camp", "ದೋಸೆ ಕ್ಯಾಂಪ್", "f57f17", "3e2723", 0),
    ("Brahmins Coffee Bar", "ಬ್ರಾಹ್ಮಣ್ಸ್ ಕಾಫಿ ಬಾರ್", "fff3e0", "4e342e", 1),
    ("Sri Lakshmi Condiments", "ಶ್ರೀ ಲಕ್ಷ್ಮಿ ಮಸಾಲೆ ಪದಾರ್ಥ", "e65100", "fffde7", 0),
    ("Karnataka Handlooms", "ಕರ್ನಾಟಕ ಹ್ಯಾಂಡ್ಲೂಮ್ಸ್", "004d40", "ffe082", 1),
    ("Cauvery Emporium", "ಕಾವೇರಿ ಎಂಪೋರಿಯಂ", "4e342e", "ffd54f", 2),
    ("Mysore Sandal", "ಮೈಸೂರು ಸ್ಯಾಂಡಲ್", "fff8e1", "1b5e20", 1),
    ("Namma Metro", "ನಮ್ಮ ಮೆಟ್ರೋ", "4a148c", "ffffff", 2),
    ("KSRTC Bus Stand", "ಕೆಎಸ್‌ಆರ್‌ಟಿಸಿ ಬಸ್ ನಿಲ್ದಾಣ", "c62828", "ffffff", 1),
    ("Auto Stand", "ಆಟೋ ಸ್ಟ್ಯಾಂಡ್", "fbc02d", "212121", 0),
    ("City Hospital", "ನಗರ ಆಸ್ಪತ್ರೆ • 24x7 Emergency", "f5f5f5", "b71c1c", 1),
    ("Police Station", "ಪೊಲೀಸ್ ಠಾಣೆ", "0d47a1", "ffffff", 2),
    ("Govt High School", "ಸರ್ಕಾರಿ ಪ್ರೌಢ ಶಾಲೆ", "2e7d32", "fff9c4", 0),
    ("SBI ATM", "ಎಸ್‌ಬಿಐ ಎಟಿಎಂ", "1565c0", "ffffff", 1),
    ("Canara Bank ATM", "ಕೆನರಾ ಬ್ಯಾಂಕ್ ಎಟಿಎಂ", "00695c", "ffffff", 0),
    ("HDFC ATM", "ಎಚ್‌ಡಿಎಫ್‌ಸಿ ಎಟಿಎಂ", "0d47a1", "ffeb3b", 1),
    ("Xerox & DTP", "ಝೆರಾಕ್ಸ್ ಮತ್ತು ಡಿಟಿಪಿ", "455a64", "ffffff", 0),
    ("Sri Ganesh Photo Studio", "ಶ್ರೀ ಗಣೇಶ್ ಫೋಟೋ ಸ್ಟುಡಿಯೋ", "4e342e", "ffe082", 1),
    ("Computer Point", "ಕಂಪ್ಯೂಟರ್ ಪಾಯಿಂಟ್", "01579b", "e1f5fe", 0),
    ("Mobile Recharge", "ಮೊಬೈಲ್ ರೀಚಾರ್ಜ್", "f57c00", "ffffff", 1),
    ("Two Wheeler Service", "ಟೂ ವೀಲರ್ ಸರ್ವಿಸ್", "263238", "ffca28", 0),
    ("Car Wash & Detailing", "ಕಾರ್ ವಾಶ್", "0277bd", "ffffff", 1),
    ("Highway Dhaba", "ಹೈವೇ ಧಾಬಾ • North Indian", "b71c1c", "ffe082", 2),
    ("Pooja Items", "ಪೂಜಾ ಸಾಮಗ್ರಿಗಳು", "e65100", "fff8e1", 0),
    ("Flowers & Garlands", "ಹೂವು ಮತ್ತು ಹಾರ", "ad1457", "fff176", 1),
    ("Vegetables & Fruits", "ತರಕಾರಿ ಮತ್ತು ಹಣ್ಣುಗಳು", "2e7d32", "ffffff", 0),
    ("Fish & Chicken Mart", "ಮೀನು ಮತ್ತು ಚಿಕನ್ ಮಾರ್ಟ್", "880e4f", "ffffff", 2),
    ("Hardware & Paints", "ಹಾರ್ಡ್‌ವೇರ್ ಮತ್ತು ಪೇಂಟ್ಸ್", "e64a19", "ffffff", 1),
    ("Cement Agency", "ಸಿಮೆಂಟ್ ಏಜೆನ್ಸಿ", "546e7a", "ffffff", 0),
    ("Electricals & Plumbing", "ಎಲೆಕ್ಟ್ರಿಕಲ್ಸ್ ಮತ್ತು ಪ್ಲಂಬಿಂಗ್", "f9a825", "212121", 1),
    ("Gold Palace Jewellers", "ಗೋಲ್ಡ್ ಪ್ಯಾಲೇಸ್ ಜುವೆಲ್ಲರ್ಸ್", "6a1b1a", "ffd700", 0),
    ("Bangles & Sarees", "ಬಳೆ ಮತ್ತು ಸೀರೆ", "c2185b", "ffeb3b", 1),
    ("Kids Wear", "ಮಕ್ಕಳ ಉಡುಗೆ", "0288d1", "ffffff", 0),
    ("Bata Footwear", "ಫುಟ್‌ವೇರ್ ಶೋರೂಮ್", "1b5e20", "ffffff", 1),
    ("Vision Opticals", "ವಿಷನ್ ಆಪ್ಟಿಕಲ್ಸ್", "263238", "4fc3f7", 0),
    ("Smile Dental Clinic", "ಸ್ಮೈಲ್ ಡೆಂಟಲ್ ಕ್ಲಿನಿಕ್", "f5f5f5", "0277bd", 1),
    ("Ayurvedic Clinic", "ಆಯುರ್ವೇದ ಕ್ಲಿನಿಕ್", "33691e", "fff8e1", 0),
    ("Petrol Pump", "ಪೆಟ್ರೋಲ್ ಪಂಪ್", "e65100", "ffffff", 1),
    ("Desi Fuel Station", "ಡೀಸೆಲ್ • ಪೆಟ್ರೋಲ್ • CNG", "1b5e20", "ffeb3b", 0),
    ("Highway Motors", "ಹೈವೇ ಮೋಟಾರ್ಸ್", "b71c1c", "ffffff", 1),
    ("Dream Homes", "ಕನಸಿನ ಮನೆಗಳು", "4a148c", "ffd54f", 0),
    ("Agarbatti & Masala", "ಅಗರಬತ್ತಿ ಮತ್ತು ಮಸಾಲೆ", "e65100", "fff3e0", 1),
    ("Bangalore Tea Stall", "ಬೆಂಗಳೂರು ಟೀ ಸ್ಟಾಲ್", "5d4037", "ffe082", 0),
    ("Mane Filter Coffee", "ಮನೆ ಫಿಲ್ಟರ್ ಕಾಫಿ", "3e2723", "ffb74d", 1),
    ("Shree Ram Cloth Center", "श्री राम क्लॉथ सेंटर", "ad1457", "ffe082", 0),
    ("Maa Bhagwati Store", "माँ भगवती स्टोर", "c62828", "ffffff", 1),
    ("Jai Ambe Kirana", "जय अंबे किराना स्टोर", "2e7d32", "ffeb3b", 0),
    ("Surya Misthan Bhandar", "सूर्य मिष्ठान भंडार", "f9a825", "6d1b00", 1),
    ("Mehta Tailors", "मेहता टेलर्स", "1565c0", "ffffff", 0),
    ("Punjabi Rasoi", "पंजाबी रसोई • Dhaba", "e65100", "fff8e1", 1),
    ("Bharat Electronics", "भारत इलेक्ट्रॉनिक्स", "0d47a1", "ffffff", 0),
    ("Shakti Tyre Works", "ಶಕ್ತಿ ಟೈರ್ ವರ್ಕ್ಸ್", "212121", "ffd54f", 1),
    ("Nandi Motors Garage", "ನಂದಿ ಮೋಟಾರ್ಸ್ ಗ್ಯಾರೇಜ್", "263238", "ff8a65", 0),
    ("Metro Tyres & Battery", "ಮೆಟ್ರೋ ಟೈರ್ಸ್ ಮತ್ತು ಬ್ಯಾಟರಿ", "c62828", "ffffff", 1),
    ("Sri Murugan Idli", "ಶ್ರೀ ಮುರುಗನ್ ಇಡ್ಲಿ", "fbc02d", "6d1b00", 0),
    ("Garden City Cafe", "ಗಾರ್ಡನ್ ಸಿಟಿ ಕೆಫೆ", "2e7d32", "ffffff", 1),
    ("Lake View Restaurant", "ಕೆರೆ ನೋಟ ರೆಸ್ಟೋರೆಂಟ್", "00695c", "ffe082", 0),
    ("Silk Saree Emporium", "ಸಿಲ್ಕ್ ಸೀರೆ ಎಂಪೋರಿಯಂ", "6a1b1a", "ffd54f", 1),
    ("Mysore Pak & Sweets", "ಮೈಸೂರು ಪಾಕ್ ಮತ್ತು ಸ್ವೀಟ್ಸ್", "fff3c4", "8e0000", 0),
    ("Bengaluru One Mall", "ಬೆಂಗಳೂರು ವನ್ ಮಾಲ್", "4a148c", "ffffff", 1),
    ("Toyota Service Center", "ಕಾರ್ ಸರ್ವಿಸ್ ಸೆಂಟರ್", "c62828", "ffffff", 0),
    ("Cafe Coffee Day", "ಕೆಫೆ ಕಾಫಿ ಡೇ", "3e2723", "ffd54f", 2),
    ("Shree Krishna Book Stall", "ಶ್ರೀ ಕೃಷ್ಣ ಬುಕ್ ಸ್ಟಾಲ್", "283593", "ffe082", 0),
    ("Sandalwood Handicrafts", "ಶ್ರೀಗಂಧ ಕರಕುಶಲ", "795548", "ffe0b2", 1),
    ("Kannada Book Depot", "ಕನ್ನಡ ಬುಕ್ ಡಿಪೋ", "b71c1c", "fff9c4", 0),
    ("Namma Bengaluru Sports", "ನಮ್ಮ ಬೆಂಗಳೂರು ಸ್ಪೋರ್ಟ್ಸ್", "0277bd", "ffffff", 1),
    ("Life Line Pharmacy", "ಲೈಫ್ ಲೈನ್ ಫಾರ್ಮಸಿ", "f5f5f5", "2e7d32", 0),
    ("Amma Canteen", "ಅಮ್ಮ ಕ್ಯಾಂಟೀನ್", "fbc02d", "b71c1c", 1),
    ("Indiranagar Social", "ಇಂದಿರಾನಗರ ಸೋಷಿಯಲ್", "263238", "ffb74d", 0),
    ("Malleshwaram Tiffins", "ಮಲ್ಲೇಶ್ವರಂ ಟಿಫಿನ್ಸ್", "f9a825", "4e2600", 1),
    ("Jayanagar 4th Block", "ಜಯನಗರ 4ನೇ ಬ್ಲಾಕ್", "1b5e20", "ffffff", 0),
    ("Basavanagudi Bakery", "ಬಸವನಗುಡಿ ಬೇಕರಿ", "5d4037", "ffe082", 1),
    ("Shivajinagar Chats", "ಶಿವಾಜಿನಗರ ಚಾಟ್ಸ್", "d84315", "fff176", 0),
    ("Commercial Street", "ಕಮರ್ಷಿಯಲ್ ಸ್ಟ್ರೀಟ್", "ad1457", "ffffff", 1),
    ("Chickpet Silks", "ಚಿಕ್ಕಪೇಟೆ ಸಿಲ್ಕ್ಸ್", "880e4f", "ffd54f", 0),
    ("KR Market Flowers", "ಕೆಆರ್ ಮಾರ್ಕೆಟ್ ಹೂವು", "e65100", "fff8e1", 1),
    ("Vidyarthi Bhavan", "ವಿದ್ಯಾರ್ಥಿ ಭವನ", "fff8e1", "b71c1c", 0),
    ("Mavalli Tiffin Rooms", "ಮಾವಳ್ಳಿ ಟಿಫಿನ್ ರೂಂ", "f5f5f0", "1b5e20", 1),
    ("Spice Route Restaurant", "ಸ್ಪೈಸ್ ರೂಟ್ ರೆಸ್ಟೋರೆಂಟ್", "6a1b1a", "ffb74d", 0),
    ("Rangoli Veg Hotel", "ರಂಗೋಲಿ ವೆಜ್ ಹೋಟೆಲ್", "2e7d32", "fff176", 1),
    ("Garden Cafe", "ಗಾರ್ಡನ್ ಕೆಫೆ", "33691e", "ffffff", 0),
    ("Tea & Snacks", "ಚಹಾ ಮತ್ತು ತಿಂಡಿ", "e65100", "fffde7", 1),
]

def make_shop_sign(en, indic, bg, fg, style, rnd):
    w, h = 512, 128
    c_bg = hexc(bg)
    c_fg = hexc(fg)
    # gradient background
    top = tuple(min(255, int(c_bg[i] * 1.12 + 8)) for i in range(3)) + (255,)
    bot = tuple(max(0, int(c_bg[i] * 0.82)) for i in range(3)) + (255,)
    img = vgrad(w, h, top, bot)
    d = ImageDraw.Draw(img)
    # subtle stripes / texture
    if style == 0:  # framed with inner line
        d.rectangle([5, 5, w - 6, h - 6], outline=c_fg, width=3)
        d.rectangle([11, 11, w - 12, h - 12], outline=c_fg, width=1)
    elif style == 1:  # accent band top/bottom
        d.rectangle([0, 0, w, 10], fill=c_fg)
        d.rectangle([0, h - 10, w, h], fill=c_fg)
        d.rectangle([3, 3, w - 4, h - 4], outline=c_fg, width=2)
    else:  # split panel, left accent block
        d.rectangle([0, 0, 70, h], fill=c_fg)
        # sun/emblem in the block
        cx, cy = 35, h // 2
        d.ellipse([cx - 22, cy - 22, cx + 22, cy + 22], outline=c_bg, width=5)
        d.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], fill=c_bg)
        d.rectangle([5, 5, w - 6, h - 6], outline=c_fg, width=2)
    # text
    tx = w // 2 + (36 if style == 2 else 0)
    mw = w - (150 if style == 2 else 44)
    draw_text(img, en, tx, 12, 56, c_fg, BOLD, 'c', mw)
    draw_text(img, indic, tx, 74, 32, c_fg, REG if style != 1 else BOLD, 'c', mw, 235)
    # rivets
    for rx in (16, w - 16):
        for ry in (h // 2,):
            d.ellipse([rx - 3, ry - 3, rx + 3, ry + 3], fill=(120, 120, 120, 255))
    return img.convert('RGB')

def build_shop_atlas(path):
    cols, rows = 8, 16
    cw, ch = 512, 128
    atlas = Image.new('RGB', (cols * cw, rows * ch), (20, 20, 20))
    rnd = random.Random(9917)
    for i, (en, ind, bg, fg, style) in enumerate(SHOPS[:cols * rows]):
        cell = make_shop_sign(en, ind, bg, fg, style, rnd)
        atlas.paste(cell, ((i % cols) * cw, (i // cols) * ch))
    atlas.save(path)
    print('signs_atlas', atlas.size, 'cells', len(SHOPS))

# ---------------------------------------------------------------- road boards
BOARDS = [
    ("Bengaluru City", "ಬೆಂಗಳೂರು ನಗರ", "←", "1b5e20", "ffffff"),
    ("Mysuru", "ಮೈಸೂರು", "→", "1b5e20", "ffffff"),
    ("Nandi Hills", "ನಂದಿ ಬೆಟ್ಟ", "→", "1b5e20", "ffffff"),
    ("Kempegowda Airport", "ಕೆಂಪೇಗೌಡ ವಿಮಾನ ನಿಲ್ದಾಣ", "→", "1b5e20", "ffffff"),
    ("Ring Road", "ವರ್ತುಲ ರಸ್ತೆ", "↑", "1b5e20", "ffffff"),
    ("Lake View", "ಕೆರೆ ನೋಟ", "→", "0d47a1", "ffffff"),
    ("MG Road", "ಎಂ.ಜಿ. ರಸ್ತೆ", "↑", "1b5e20", "ffffff"),
    ("City Market", "ನಗರ ಮಾರುಕಟ್ಟೆ", "→", "1b5e20", "ffffff"),
    ("Toll Plaza 500 m", "ಶುಲ್ಕ ವಸೂಲಿ ಕೇಂದ್ರ", "↑", "f9a825", "1a1a1a"),
    ("BUS STAND", "ಬಸ್ ನಿಲ್ದಾಣ", "", "c62828", "ffffff"),
    ("NAMMA METRO", "ನಮ್ಮ ಮೆಟ್ರೋ", "", "4a148c", "ffffff"),
    ("MG Road Metro", "ಎಂ.ಜಿ. ರಸ್ತೆ ಮೆಟ್ರೋ ನಿಲ್ದಾಣ", "", "4a148c", "ffffff"),
    ("CITY HOSPITAL", "ನಗರ ಆಸ್ಪತ್ರೆ", "→", "ffffff", "c62828"),
    ("HIGH SCHOOL", "ಪ್ರೌಢ ಶಾಲೆ", "→", "fbc02d", "1a1a1a"),
    ("POLICE STATION", "ಪೊಲೀಸ್ ಠಾಣೆ", "→", "0d47a1", "ffffff"),
    ("PETROL • DIESEL", "ಪೆಟ್ರೋಲ್ ₹106.5 • ಡೀಸೆಲ್ ₹94.2", "", "e65100", "ffffff"),
    ("गाड़ी धीरे चलाइए", "Drive Slowly • ವಾಹನ ನಿಧಾನವಾಗಿ", "", "fbc02d", "1a1a1a"),
    ("सुरक्षा पहले", "Safety First • ರಕ್ಷಣೆ ಮೊದಲು", "", "fbc02d", "1a1a1a"),
    ("Better Late Than Never", "सुरक्षित रहें • ಸುರಕ್ಷಿತವಾಗಿ ಚಲಾಯಿಸಿ", "", "1b5e20", "ffffff"),
    ("AUTO STAND", "ಆಟೋ ಸ್ಟ್ಯಾಂಡ್", "", "fbc02d", "1a1a1a"),
    ("PARKING", "ವಾಹನ ನಿಲುಗಡೆ", "P", "0d47a1", "ffffff"),
    ("NO PARKING", "ನಿಲುಗಡೆ ನಿಷೇಧ", "", "ffffff", "c62828"),
    ("HORN PROHIBITED", "ಹಾರ್ನ್ ನಿಷೇಧ", "", "ffffff", "c62828"),
    ("SPEED BREAKER", "ವೇಗ ತಡೆ", "", "fbc02d", "1a1a1a"),
    ("ACCIDENT ZONE", "ಅಪಘಾತ ವಲಯ • Go Slow", "", "c62828", "ffffff"),
    ("WELCOME TO BENGALURU", "ಬೆಂಗಳೂರಿಗೆ ಸ್ವಾಗತ", "", "0d47a1", "ffeb3b"),
    ("THANK YOU • VISIT AGAIN", "ಪುನಃ ಬನ್ನಿ", "", "1b5e20", "ffffff"),
    ("GARAGE & SERVICE", "ಗ್ಯಾರೇಜ್ ಮತ್ತು ಸರ್ವಿಸ್", "→", "263238", "ffca28"),
    ("SILK FACTORY OUTLET", "ರೇಷ್ಮೆ ಫ್ಯಾಕ್ಟರಿ ಔಟ್ಲೆಟ್", "→", "6a1b1a", "ffd54f"),
    ("GARDEN CITY", "ನಮ್ಮ ಬೆಂಗಳೂರು", "", "2e7d32", "ffffff"),
    ("METRO STATION", "ಮೆಟ್ರೋ ನಿಲ್ದಾಣ", "↑", "4a148c", "ffffff"),
    ("TOLL PLAZA", "ಶುಲ್ಕ ವಸೂಲಿ", "", "f9a825", "1a1a1a"),
]

def make_board(en, indic, arrow, bg, fg):
    w, h = 512, 128
    c_bg, c_fg = hexc(bg), hexc(fg)
    top = tuple(min(255, int(c_bg[i] * 1.1 + 6)) for i in range(3)) + (255,)
    bot = tuple(max(0, int(c_bg[i] * 0.85)) for i in range(3)) + (255,)
    img = vgrad(w, h, top, bot)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([5, 5, w - 6, h - 6], radius=10, outline=c_fg, width=4)
    d.rounded_rectangle([13, 13, w - 14, h - 14], radius=6, outline=c_fg, width=1)
    ax0 = 20
    if arrow:
        # draw vector arrow in a panel on the right
        ax, ay = w - 64, h // 2
        if arrow == '→':
            d.rectangle([ax - 40, ay - 8, ax + 16, ay + 8], fill=c_fg)
            d.polygon([(ax + 14, ay - 26), (ax + 46, ay), (ax + 14, ay + 26)], fill=c_fg)
        elif arrow == '←':
            d.rectangle([ax - 16, ay - 8, ax + 40, ay + 8], fill=c_fg)
            d.polygon([(ax - 14, ay - 26), (ax - 46, ay), (ax - 14, ay + 26)], fill=c_fg)
        else:
            d.rectangle([ax - 8, ay - 12, ax + 8, ay + 38], fill=c_fg)
            d.polygon([(ax - 26, ay - 10), (ax, ay - 42), (ax + 26, ay - 10)], fill=c_fg)
        tx = (w - 96) // 2 + 4
        mw = w - 150
    else:
        tx = w // 2
        mw = w - 64
    en_size = 54 if len(en) < 16 else (44 if len(en) < 24 else 36)
    draw_text(img, en, tx, 10, en_size, c_fg, BOLD, 'c', mw)
    draw_text(img, indic, tx, 72, 33, c_fg, REG, 'c', mw, 235)
    return img.convert('RGB')

def build_road_signs(path):
    cols, rows = 4, 8
    cw, ch = 512, 128
    atlas = Image.new('RGB', (cols * cw, rows * ch), (20, 20, 20))
    for i, b in enumerate(BOARDS[:cols * rows]):
        atlas.paste(make_board(*b), ((i % cols) * cw, (i // cols) * ch))
    atlas.save(path)
    print('road_signs', atlas.size, len(BOARDS))

# ------------------------------------------------------------------ hoardings
def make_hoarding(kind):
    w, h = 1024, 512
    if kind == 0:  # Namma Bengaluru
        img = vgrad(w, h, hexc('7e57c2'), hexc('ffb74d'))
        d = ImageDraw.Draw(img)
        # skyline silhouette
        rnd = random.Random(7)
        x = 0
        while x < w:
            bw = rnd.randint(36, 80); bh = rnd.randint(120, 300)
            d.rectangle([x, h - bh, x + bw - 6, h], fill=hexc('2b1b4d'))
            for wy in range(h - bh + 14, h - 10, 22):
                for wx in range(x + 8, x + bw - 12, 16):
                    if rnd.random() < 0.55:
                        d.rectangle([wx, wy, wx + 7, wy + 10], fill=hexc('ffd54f'))
            x += bw
        draw_text(img, "Namma Bengaluru", w // 2, 36, 92, hexc('ffffff'), BOLD, 'c', w - 80)
        draw_text(img, "ನಮ್ಮ ಬೆಂಗಳೂರು • Garden City • Silicon Valley of India", w // 2, 160, 42, hexc('fff8e1'), BOLD, 'c', w - 80)
        d.rounded_rectangle([250, 250, w - 250, 330], radius=40, fill=hexc('e65100'))
        draw_text(img, "Discover. Drive. Delight.", w // 2, 266, 36, hexc('ffffff'), BOLD, 'c', w - 560)
    elif kind == 1:  # Karnataka Tourism
        img = vgrad(w, h, hexc('e65100'), hexc('ffca28'))
        d = ImageDraw.Draw(img)
        # sun
        d.ellipse([700, 50, 920, 270], fill=hexc('fff176'))
        # hills
        d.polygon([(0, 512), (0, 380), (180, 280), (360, 400), (540, 300), (760, 420), (920, 340), (1024, 400), (1024, 512)], fill=hexc('2e7d32'))
        d.polygon([(0, 512), (0, 440), (240, 360), (460, 450), (700, 380), (1024, 460), (1024, 512)], fill=hexc('1b5e20'))
        # palm
        d.rectangle([120, 300, 136, 512], fill=hexc('4e342e'))
        for a in range(0, 360, 40):
            d.line([(128, 300), (128 + 110 * math.cos(math.radians(a)), 300 + 70 * math.sin(math.radians(a)))], fill=hexc('1b5e20'), width=12)
        draw_text(img, "Karnataka", 590, 40, 110, hexc('3e2723'), BOLD, 'c', 620)
        draw_text(img, "One State • Many Worlds", 590, 168, 46, hexc('ffffff'), BOLD, 'c', 640)
        draw_text(img, "ಒಂದು ರಾಜ್ಯ • ಅನೇಕ ಜಗತ್ತುಗಳು", 590, 228, 34, hexc('fff8e1'), REG, 'c', 640)
    elif kind == 2:  # Filter coffee
        img = vgrad(w, h, hexc('4e342e'), hexc('a1887f'))
        d = ImageDraw.Draw(img)
        # coffee cup
        d.ellipse([90, 150, 430, 440], fill=hexc('f5f0e6'))
        d.ellipse([140, 190, 380, 400], fill=hexc('3e2723'))
        d.ellipse([180, 225, 340, 365], fill=hexc('8d6e63'))
        d.arc([120, 130, 400, 360], 200, 340, fill=hexc('ffffff'), width=16)
        draw_text(img, "Filter Coffee", 660, 96, 104, hexc('fff3e0'), BOLD, 'c', 640)
        draw_text(img, "ಫಿಲ್ಟರ್ ಕಾಫಿ • Aha! Bella Coffee", 660, 226, 40, hexc('ffcc80'), BOLD, 'c', 640)
        d.rounded_rectangle([400, 316, 920, 412], radius=20, fill=hexc('c62828'))
        draw_text(img, "Since 1965 • Freshly Brewed", 660, 338, 36, hexc('ffffff'), BOLD, 'c', 480)
    else:  # Real estate hoarding
        img = vgrad(w, h, hexc('0277bd'), hexc('b3e5fc'))
        d = ImageDraw.Draw(img)
        # house silhouette
        d.polygon([(80, 380), (300, 200), (520, 380)], fill=hexc('c62828'))
        d.rectangle([130, 380, 470, 512], fill=hexc('f5f5f0'))
        d.rectangle([360, 400, 430, 512], fill=hexc('4e342e'))
        d.rectangle([170, 410, 260, 470], fill=hexc('4fc3f7'))
        d.rectangle([280, 410, 330, 512], fill=hexc('4e342e'))
        draw_text(img, "Dream Homes", 700, 50, 100, hexc('0d47a1'), BOLD, 'c', 600)
        draw_text(img, "2BHK & 3BHK Villas from ₹48 Lakh*", 700, 168, 40, hexc('1a237e'), BOLD, 'c', 620)
        draw_text(img, "ಕನಸಿನ ಮನೆಗಳು • ಗೇಟೆಡ್ ಕಮ್ಯುನಿಟಿ", 700, 228, 34, hexc('37474f'), REG, 'c', 620)
        d.rounded_rectangle([420, 320, 940, 430], radius=24, fill=hexc('fbc02d'))
        draw_text(img, "Book Your Site Visit Today!", 680, 350, 38, hexc('3e2723'), BOLD, 'c', 500)
    return img.convert('RGB')

def build_hoardings(path):
    atlas = Image.new('RGB', (2048, 1024), (10, 10, 10))
    for i in range(4):
        atlas.paste(make_hoarding(i), ((i % 2) * 1024, (i // 2) * 512))
    atlas.save(path)
    print('hoardings', atlas.size)

if __name__ == '__main__':
    os.makedirs('assets/world', exist_ok=True)
    build_shop_atlas('assets/world/signs_atlas.png')
    build_road_signs('assets/world/road_signs.png')
    build_hoardings('assets/world/hoardings.png')
