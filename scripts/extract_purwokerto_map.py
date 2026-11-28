"""Build the bundled Purwokerto atlas from its twelve local zoom-13 MVT files.

Usage: python scripts/extract_purwokerto_map.py build/ui-overhaul/peta-tiles
Input filenames, source URL and license are documented in assets/maps/NOTICE.txt.
"""

import argparse
from collections import defaultdict
import gzip
import json
import math
from pathlib import Path


def varint(data, index):
    value = shift = 0
    while True:
        byte = data[index]
        index += 1
        value |= (byte & 127) << shift
        if byte < 128:
            return value, index
        shift += 7


def integers(data):
    index = 0
    while index < len(data):
        value, index = varint(data, index)
        yield value


def fields(data):
    """Read protobuf fields without requiring a GIS toolchain."""
    index = 0
    while index < len(data):
        tag, index = varint(data, index)
        wire = tag & 7
        if wire == 0:
            value, index = varint(data, index)
        else:
            if wire == 2:
                size, index = varint(data, index)
            else:
                size = {1: 8, 5: 4}[wire]
            value = data[index:index + size]
            index += size
        yield tag >> 3, value


def paths(geometry):
    commands = iter(integers(geometry))
    x = y = 0
    path = []
    for command in commands:
        opcode = command & 7
        for _ in range(command >> 3):
            if opcode == 7:  # MVT ClosePath
                continue
            if opcode == 1 and path:
                yield path
                path = []
            dx, dy = next(commands), next(commands)
            x += (dx >> 1) ^ -(dx & 1)
            y += (dy >> 1) ^ -(dy & 1)
            path.append((x, y))
    if path:
        yield path


def clip_line(line, extent):
    """Liang–Barsky segment clipping removes overlapping tile buffers."""
    result = []
    for (x, y), (bx, by) in zip(line, line[1:]):
        dx, dy = bx - x, by - y
        lo, hi = 0, 1
        for p, q in [(-dx, x), (dx, extent - x), (-dy, y), (dy, extent - y)]:
            if p == 0 and q < 0:
                hi = lo
            elif p < 0:
                lo = max(lo, q / p)
            elif p > 0:
                hi = min(hi, q / p)
            if hi <= lo:
                break
        if hi <= lo:
            continue
        a, b = (x + lo * dx, y + lo * dy), (x + hi * dx, y + hi * dy)
        if not result or a != result[-1]:
            if result:
                yield result
            result = [a]
        result.append(b)
    if result:
        yield result


def clip_ring(ring, extent):
    """Sutherland–Hodgman clipping against the four sides of the tile."""
    for axis, edge, sign in [(0, 0, 1), (0, extent, -1), (1, 0, 1), (1, extent, -1)]:
        if not ring:
            break
        output = []
        previous = ring[-1]
        for current in ring:
            a, b = sign * (previous[axis] - edge), sign * (current[axis] - edge)
            if (a >= 0) != (b >= 0):
                t = a / (a - b)
                output.append(tuple(p + t * (q - p) for p, q in zip(previous, current)))
            if b >= 0:
                output.append(current)
            previous = current
        ring = output
    return ring


def simplify(points, tolerance):
    if len(points) <= 2:
        return points
    (ax, ay), (bx, by) = points[0], points[-1]
    dx, dy = bx - ax, by - ay
    length_squared = dx * dx + dy * dy
    farthest, split = 0, 0
    for i, (x, y) in enumerate(points[1:-1], 1):
        projection = ((x - ax) * dx + (y - ay) * dy) / length_squared if length_squared else 0
        t = min(1, max(0, projection))
        distance = (x - ax - t * dx) ** 2 + (y - ay - t * dy) ** 2
        if distance > farthest:
            farthest, split = distance, i
    if farthest <= tolerance ** 2:
        return [points[0], points[-1]]
    return simplify(points[:split + 1], tolerance)[:-1] + simplify(points[split:], tolerance)


def signed_area(ring):
    return sum(x * by - bx * y for (x, y), (bx, by) in zip(ring, ring[1:] + ring[:1])) / 2


def pack(path, x, y, extent):
    coordinates = []
    for u, v in path:
        lon = (x + u / extent) / 8192 * 360 - 180
        lat = math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * (y + v / extent) / 8192))))
        point = [round(lat * 100000) + 740000, round(lon * 100000) - 10924000]
        if point != coordinates[-2:]:
            coordinates.extend(point)
    return coordinates


CLASSES = {
    'transportation': {
        **dict.fromkeys(['motorway', 'trunk', 'primary', 'secondary'], 'main'),
        'tertiary': 'street', 'rail': 'rail',
    },
    'waterway': dict.fromkeys(['river', 'stream', 'canal'], 'water'),
    'landcover': {'wood': 'wood', 'grass': 'grass', 'farmland': 'farmland'},
    'park': {'sustainable': 'park', 'national_park': 'park'},
    'water': {'river': 'surfaceWater', 'lake': 'surfaceWater'},
    'landuse': {'university': 'campus', 'pitch': 'grass'},
}


def features(tile):
    data = tile.read_bytes()
    if data.startswith(b'\x1f\x8b'):
        data = gzip.decompress(data)
    for key, layer in fields(data):
        if key != 3:
            continue
        parts = defaultdict(list)
        for field, value in fields(layer):
            parts[field].append(value)
        classes = CLASSES.get(parts[1][0].decode())
        if classes is None:
            continue
        keys = [v.decode() for v in parts[3]]
        values = [next(fields(v)) for v in parts[4]]
        extent = parts.get(5, [4096])[0]
        for record in parts[2]:
            feature = dict(fields(record))
            tags = iter(integers(feature.get(2, b'')))
            for key, index in zip(tags, tags):
                value_type, value = values[index]
                if keys[key] == 'class' and value_type == 1:
                    group = classes.get(value.decode())
                    if group is not None:
                        yield group, extent, feature[3], paths(feature[4])
                    break


def build(directory):
    lines, areas = defaultdict(list), defaultdict(list)
    for x in range(6580, 6584):
        for y in range(4264, 4267):
            for group, extent, kind, geometry in features(directory / f'{x}_{y}.pbf'):
                polygon = None
                for path in geometry:
                    if kind == 2:
                        for segment in clip_line(path, extent):
                            coords = pack(simplify(segment, 2), x, y, extent)
                            if len(coords) >= 4:
                                lines[group].append(coords)
                        continue
                    if kind != 3:
                        continue
                    # MVT outer rings are clockwise in screen coordinates.
                    outer = signed_area(path) > 0
                    if outer:
                        polygon = None
                    ring = clip_ring(path, extent)
                    # Tiny fields disappear at the regional atlas scale. Water
                    # is kept to a finer tolerance so thin channels survive.
                    water = group == 'surfaceWater'
                    if abs(signed_area(ring)) < (80 if water else 1000):
                        continue
                    coords = pack(simplify(ring + ring[:1], 2 if water else 5)[:-1], x, y, extent)
                    if len(coords) < 6:
                        continue
                    if outer:
                        polygon = [coords]
                        areas[group].append(polygon)
                    elif polygon is not None:
                        polygon.append(coords)
    return {'lines': lines, 'areas': areas}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('tiles', type=Path)
    args = parser.parse_args()
    data = build(args.tiles)
    target = Path(__file__).resolve().parents[1] / 'assets/maps/purwokerto.json'
    target.write_text(json.dumps(data, separators=(',', ':')), encoding='utf-8')
    print(target.name, target.stat().st_size, 'bytes')
