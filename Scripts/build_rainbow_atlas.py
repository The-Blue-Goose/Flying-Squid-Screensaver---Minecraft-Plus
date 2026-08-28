from pathlib import Path
import colorsys
import math
import sys

from PIL import Image


PHASE_COUNT = 24
CELL_SIZE = 64
FRAME_COUNT = 10


def main():
    if len(sys.argv) != 3:
        raise SystemExit("usage: build_rainbow_atlas_v3.py original-squids.png output.png")
    original = Image.open(sys.argv[1]).convert("RGBA").crop((0, 0, CELL_SIZE, CELL_SIZE * FRAME_COUNT))
    output = Image.new("RGBA", (CELL_SIZE * PHASE_COUNT, CELL_SIZE * FRAME_COUNT), (0, 0, 0, 0))
    source = original.load()
    destination = output.load()

    visible_luminances = []
    for red, green, blue, alpha in original.getdata():
        if alpha:
            visible_luminances.append(0.2126 * red + 0.7152 * green + 0.0722 * blue)
    low = min(visible_luminances)
    high = max(visible_luminances)

    for phase in range(PHASE_COUNT):
        phase_offset = phase / PHASE_COUNT
        for y in range(original.height):
            local_y = (y % CELL_SIZE) / (CELL_SIZE - 1)
            for x in range(original.width):
                red, green, blue, alpha = source[x, y]
                if not alpha:
                    continue
                # Keep Mojang's brightest face/body dots and tentacle glints
                # as a fixed white foreground mask over the moving RGB wave.
                if (red, green, blue) == (135, 208, 168):
                    destination[phase * CELL_SIZE + x, y] = (255, 255, 255, alpha)
                    continue
                luminance = (0.2126 * red + 0.7152 * green + 0.0722 * blue - low) / (high - low)
                luminance = max(0.0, min(1.0, luminance))

                # A diagonal spatial color wave advances through 24 phases.
                # Every original visible pixel participates, while brightness
                # retains the source sprite's face, edges, and voxel shading.
                spatial = (x / (CELL_SIZE - 1)) * 0.88 + local_y * 0.28
                hue = (spatial - phase_offset) % 1.0
                saturation = 0.88
                value = 0.34 + 0.66 * math.sqrt(luminance)
                out_red, out_green, out_blue = colorsys.hsv_to_rgb(hue, saturation, value)
                destination[phase * CELL_SIZE + x, y] = (
                    round(out_red * 255),
                    round(out_green * 255),
                    round(out_blue * 255),
                    alpha,
                )

    path = Path(sys.argv[2])
    path.parent.mkdir(parents=True, exist_ok=True)
    output.save(path, optimize=True)
    print(f"wrote {path}: {output.size}, phases={PHASE_COUNT}, alpha={output.getchannel('A').getextrema()}")


if __name__ == "__main__":
    main()
