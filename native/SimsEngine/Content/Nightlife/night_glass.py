import numpy as np


def tube_profile(points, facing):
    if not len(points):
        return facing
    cells = ((points - points.min(axis=0))*14).astype(int) + 1
    peaks = np.zeros(tuple(cells.max(axis=0)+2))
    np.maximum.at(peaks, tuple(cells.T), facing)
    for axis in range(3):
        peaks = np.maximum.reduce([np.roll(peaks, offset, axis) for offset in (-1,0,1)])
    return facing / np.maximum(.5, peaks[tuple(cells.T)])


def tubing(props, mask, facing, tint, powered, *, accent=False):
    light = np.asarray(tint)
    rim = np.clip(facing, 0, 1)
    if powered:
        hue = light / max(1., light.max())
        start, edge, center, glint = (.68, .21, .52, .16) if accent else (.62, .25, .71, .47)
        core = np.clip((rim - start) / (1 - start), 0, 1)**2
        props[mask,18:21] = hue * (edge + center*rim[:,None]**2) + (glint + .10*hue)*core[:,None]
        props[mask,21] = .94
    else:
        props[mask,18:21] = .21 * np.exp(-((rim[:,None]-.68)/.092)**2)


def bounce(x, props, emitters):
    if not emitters.any():
        return
    cells = ((x - x.min(axis=0))*18).astype(int) + 3
    shape = tuple(cells.max(axis=0)+4)
    indices = np.ravel_multi_index(cells.T, shape)
    bins = indices[emitters]
    count = np.bincount(bins, minlength=np.prod(shape))
    light = np.stack([np.bincount(bins, weights=c, minlength=len(count))
                      for c in props[emitters,18:21].T], axis=1)
    light /= np.maximum(1, count[:,None])
    light -= .92*light.min(axis=1, keepdims=True)
    field = light.reshape(*shape, 3)
    for axis in range(3):
        field = sum(w*np.roll(field, k, axis) for k,w in enumerate((.05,.2,.6,1,.6,.2,.05), -3))
    receive = ~emitters
    props[receive,18:21] += .023*field.reshape(-1,3)[indices[receive]]
