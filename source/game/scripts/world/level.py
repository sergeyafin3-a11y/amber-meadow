# Ровная площадка под мельницей на холме (после bake_world.py): python3 level.py <папка art/tex/world>
import numpy as np, sys
from PIL import Image
f = sys.argv[1] + '/height.png'; a = np.array(Image.open(f)); H = np.frombuffer(a.tobytes(), np.float32).reshape(a.shape[:2]).copy()
z, x = np.mgrid[0:H.shape[0], 0:H.shape[1]]; x = x - 240; z = z - 240
for px, pz, r0, r1 in [(40, -63, 4.6, 11.0)]:
    d = np.hypot(x - px, z - pz); lv = np.median(H[d < r0]); t = np.clip((r1 - d) / (r1 - r0), 0, 1); t = t * t * (3 - 2 * t); print(px, pz, lv, H[d < r0].min(), H[d < r0].max()); H = H + (lv - H) * t
H = (np.round(H * 128) / 128).astype(np.float32)
Image.fromarray(np.frombuffer(H.tobytes(), np.uint8).reshape(a.shape), 'RGBA').save(f)
