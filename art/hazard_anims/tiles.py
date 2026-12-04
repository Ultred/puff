"""Repeating pieces: the pitch of a pattern and the rows that tile without a seam."""
import numpy as np

SOLID = 128


def pitch(alpha: np.ndarray, axis: int, low: int = 20, high: int = 260) -> float:
    """The pattern's repeat along an axis (0: down, 1: across), from the autocorrelation of its coverage."""
    profile = (alpha >= SOLID).sum(axis=1 - axis).astype(np.float64)
    profile -= profile.mean()
    corr = np.correlate(profile, profile, "full")[len(profile) - 1:]
    high = min(high, len(corr) - 2)
    lag = int(np.argmax(corr[low:high]) + low)
    # Sub-pixel: the peak of a parabola through the best lag and its neighbours.
    y0, y1, y2 = corr[lag - 1], corr[lag], corr[lag + 1]
    curve = y0 - 2 * y1 + y2
    return lag + 0.5 * (y0 - y2) / curve if curve < 0 else float(lag)


def seamless(piece: np.ndarray, low: int = 20, high: int = 260) -> tuple[np.ndarray, int, int, float]:
    """The rows [start, start + period) of one whole repeat whose following rows match its first rows best, so copies
    stacked end to end continue the drawing; the period is searched around the pattern's pitch down. Returns the tile,
    start, period and the join's mean difference (premultiplied RGBA, 0..1) over 3 rows."""
    pm = piece.astype(np.float32) / 255.0
    pm[..., :3] *= pm[..., 3:4]
    rough = int(round(pitch(piece[..., 3], 0, low, high)))
    best = (np.inf, 0, rough)
    for period in range(rough - 4, rough + 5):
        for start in range(0, pm.shape[0] - period - 3):
            # A few rows past the join, so slopes match as well as positions.
            diff = float(np.abs(pm[start:start + 3] - pm[start + period:start + period + 3]).mean())
            if diff < best[0]:
                best = (diff, start, period)
    diff, start, period = best
    return piece[start:start + period], start, period, diff
