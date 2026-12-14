"""Bake original periodic sea slopes, cloud density and foam strands into a linear data texture."""
from pathlib import Path
import numpy as np
from PIL import Image

SIZE = 1024


def standard(a):
    return (a - a.mean()) / a.std()


def sample(a, y, x):
    # Bilinear sampling across the tile seam, including negative coordinates.
    i, j = np.floor(y).astype(int), np.floor(x).astype(int)
    u, v = x - j, y - i
    return sum(a[(i+dy) % SIZE, (j+dx) % SIZE] * (u if dx else 1-u) * (v if dy else 1-v)
               for dy in range(2) for dx in range(2))


def bake():
    random = np.random.default_rng(32815)
    k = np.fft.fftfreq(SIZE) * SIZE
    x, y = k[None, :], k[:, None]
    w = np.maximum(1., np.hypot(x, y))

    def band(frequency, exponent=1.55):
        # Independent low and high bands avoid a single repeated FBM silhouette.
        amp = np.exp(-0.5*(frequency/w)**2) * w**(-exponent)
        return standard(np.fft.ifft2(np.fft.fft2(random.standard_normal(w.shape))*amp).real)

    # Broad wind spectrum. Integrate only the derivatives, as the large swells
    # themselves are measured by the buoyancy probes and the vertex shader.
    alignment = (0.27*x + 0.96*y)/w
    spectrum = ((0.2 + alignment**2) * np.exp(-0.5*(9./w)**2 - (w/185.)**2) / w**2.15)
    height = np.fft.fft2(random.standard_normal(w.shape)) * spectrum
    slopes = [standard(np.fft.ifft2(1j*axis*height).real) for axis in (x, y)]

    a, b = np.indices((SIZE, SIZE))
    da, db = band(7)*8.0 + band(32)*2.1, band(7)*8.0 + band(38)*2.0
    billow = np.abs(band(6, 1.8)) + .48*np.abs(band(28)) + .18*np.abs(band(83))
    clouds = sample(band(3.8, 1.87) - .72*standard(billow), a+da, b+db)
    cells = sample(band(27, 2.15), a+da, b+db)
    fibers = np.exp(-4*np.abs(cells)) + .42*np.exp(-6*np.abs(band(55, 1.85)))
    spume = fibers*.72 + band(19)*.14 + band(89)*.14 + band(4)*.07
    channels = [0.5 + 0.162*v for v in slopes] + [
        .5 + .18*standard(clouds), .5 + .205*standard(spume)]
    pixels = np.clip(np.stack(channels, axis=-1) * 255, 0, 255).round().astype('uint8')
    target = Path(__file__).resolve().parents[1] / 'game/art/weather.png'
    Image.fromarray(pixels).save(target)


if __name__ == '__main__':
    bake()
