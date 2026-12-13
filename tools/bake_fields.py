"""Generate tiling data for the wave normals, clouds, paint and foam."""
from pathlib import Path
import numpy as np
from PIL import Image

SIZE = 512
rng = np.random.default_rng(540)
Y, X = np.indices((SIZE, SIZE)) / SIZE


def field(n):
    grid = rng.uniform(-1, 1, (n, n))
    x, y = X * n, Y * n
    i, j = x.astype(int), y.astype(int)
    a, b = x - i, y - j
    a, b = a*a*(3 - 2*a), b*b*(3 - 2*b)
    return sum(grid[(j+v) % n, (i+u) % n] * (a if u else 1-a) * (b if v else 1-b)
               for u in range(2) for v in range(2))


def cells(n):
    grid = rng.uniform(.05, .95, (n, n, 2))
    x, y = X * n, Y * n
    i, j = x.astype(int), y.astype(int)
    dist = []
    for u in [-1, 0, 1]:
        for v in [-1, 0, 1]:
            q = grid[(j+v) % n, (i+u) % n]
            dist.append(np.hypot(q[..., 0]+i+u-x, q[..., 1]+j+v-y))
    a, b = np.partition(np.array(dist), 1, axis=0)[:2]
    return (b-a)*1.8


def normalized(arr):
    return np.clip(.5 + .19 * (arr - arr.mean()) / arr.std(), 0, 1)


height = sum(field(n) * 0.58**i for i,n in enumerate([6,12,24,48,96,192]))
dx = normalized(np.roll(height, 1, 1)-np.roll(height, -1, 1))
dz = normalized(np.roll(height, 1, 0)-np.roll(height, -1, 0))
clouds = normalized(height)
lace = np.clip(.82*cells(15) + .28*cells(35), 0, 1)
data = np.stack([dx, dz, clouds, lace], -1)
output = Path(__file__).resolve().parents[1] / 'game/art/fields.png'
Image.fromarray((data*255).round().astype('uint8')).save(output)
