"""Draw four original spruce sprays with padded RGB and antialiased coverage."""
import random
from pathlib import Path
from PIL import Image, ImageDraw

size = 1024
atlas = Image.new("RGBA", (2048, 2048))
for variant in range(4):
    rng = random.Random(19940 + variant)
    scale = 2
    tile = Image.new("RGBA", (size * scale,) * 2, (45, 70, 40, 0))
    draw = ImageDraw.Draw(tile)
    def line(points, color, width):
        draw.line([(round(x * scale), round(y * scale)) for x, y in points],
                  fill=(*color, 255), width=round(width * scale))
    line([(32, 505), (540, 521), (990, 483)], (95, 78, 49), 14)
    for i in range(26):
        along = i / 26
        x = 70 + 865 * along
        for sign in (-1, 1):
            length = (1 - along) ** 0.65 * rng.uniform(270, 460)
            y = 505 + rng.uniform(-18, 18)
            tip = (min(980, x + length * 0.67), y + sign * length * 0.87)
            line([(x, y), tip], (78, 75, 43), 6)
            for needle in range(12):
                fraction = needle / 12
                px = x + (tip[0] - x) * fraction
                py = y + (tip[1] - y) * fraction
                needle_length = rng.uniform(21, 60) * (1 - 0.55 * fraction)
                for side in (-1, 1):
                    shade = rng.uniform(0.75, 1.22) + variant * 0.055
                    color = tuple(int(c * shade) for c in (61, 93, 49))
                    line([(px, py), (min(994, px + needle_length),
                                     py + side * needle_length * 0.52)],
                         color, rng.uniform(5, 9))
    tile = tile.resize((size, size), Image.Resampling.LANCZOS)
    atlas.paste(tile, ((variant % 2) * size, (variant // 2) * size))
atlas.save(Path(__file__).parent / "maps/needles.png")
