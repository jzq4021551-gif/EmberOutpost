"""Render the original containment-room loop and mutant ground impact."""

import argparse
from pathlib import Path
import wave

import numpy as np


SR = 44100
TAU = 2.0 * np.pi
SECONDS = 14
DEFAULT = Path(__file__).resolve().parents[1] / "game" / "audio" / "sounds"


def rms(samples):
    return np.sqrt(np.mean(samples ** 2))


def airflow(rng, length, lo, hi):
    """Filtered random Fourier coefficients wrap at the sample boundary."""
    f = np.fft.rfftfreq(length, 1 / SR)
    bins = np.flatnonzero((lo < f) & (f < hi))
    mask = np.sin(np.pi * (f[bins] - lo) / (hi - lo))
    spectrum = np.zeros(len(f), dtype=np.complex128)
    spectrum[bins] = mask * (rng.normal(size=len(bins)) + 1j * rng.normal(size=len(bins)))
    x = np.fft.irfft(spectrum, n=length)
    return x / rms(x)


def drip(t, pitch):
    # A water bubble's fast upward chirp followed by two damped steel modes.
    chirp = np.sin(TAU * pitch * (t + 0.006 * np.exp(-t / 0.013)))
    sound = chirp * np.exp(-t / 0.026)
    sound += 0.47 * np.sin(TAU * pitch * 1.61 * t) * np.exp(-t / 0.079)
    sound += 0.18 * np.sin(TAU * pitch * 2.31 * t) * np.exp(-t / 0.121)
    return sound * (1 - np.exp(-t / 0.0012))


def lab_air():
    rng = np.random.default_rng(51071)
    size = SECONDS * SR
    phase = TAU * np.arange(size) / size
    # The blade pass and its modulation use integer cycles per loop. Both
    # channels share the motor but not the higher-frequency air turbulence.
    fan = 1299 * phase + 0.91 * np.sin(3 * phase) + 0.26 * np.sin(7 * phase)
    drive = (0.37 * np.sin(fan) + 0.19 * np.sin(2 * fan + 0.3)
             + 0.09 * np.sin(3 * fan + 1.5)) * (1 + 0.17 * np.sin(2 * phase))
    bottom = airflow(rng, size, 68, 180)
    drone = drive + 0.31 * bottom
    tracks = []
    for side in (-1, 1):
        air = 0.49 * airflow(rng, size, 91, 304)
        air += 0.30 * airflow(rng, size, 204, 533)
        air += 0.15 * airflow(rng, size, 480, 1940)
        air += 0.042 * airflow(rng, size, 1540, 4090)
        flow = 0.94 + 0.16 * np.sin(phase + side) + 0.11 * np.sin(4 * phase + 0.4 * side)
        air *= flow * (1 + 0.048 * np.sin(183 * phase + side))
        room = drone + air + 0.072 * np.sin(2196 * phase + 1.4 * np.sin(phase + side))
        tracks.append(room)
    room = np.column_stack(tracks)
    t = np.arange(SR) / SR
    for stamp, pitch, pan, volume in [(2.08, 1653, -0.5, 1.15), (2.43, 1447, -0.45, 0.57),
                                      (9.14, 1883, 0.5, 0.90)]:
        drop = drip(t, pitch)
        for delay, gain, angle in [(0, volume, pan), (0.062, volume * 0.22, -pan),
                                    (0.118, volume * 0.096, 0)]:
            i = round(SR * (stamp + delay))
            stereo = np.sqrt([1 - angle, 1 + angle])
            room[i:i + len(t)] += drop[:, None] * gain * stereo
    room -= np.mean(room, axis=0)
    return room * (10 ** (-17.2 / 20) / rms(room))


def slam():
    rng = np.random.default_rng(51072)
    t = np.arange(round(0.84 * SR)) / SR
    # Two impacts hit the floor a few milliseconds apart. A short brittle
    # layer carries the strike on laptop speakers without boosting sub-bass.
    x = np.zeros_like(t)
    for start, f, gain in [(0, 68, 1.0), (0.017, 93, 0.61)]:
        u = np.maximum(0, t - start)
        phase = TAU * (f * u + 2.09 * (1 - np.exp(-u / 0.014)))
        body = np.sin(phase) + 0.27 * np.sin(2.008 * phase)
        x += gain * body * np.exp(-u / 0.108)
    x += 0.52 * airflow(rng, len(t), 65, 305) * np.exp(-t / 0.095)
    x += 0.51 * airflow(rng, len(t), 325, 2040) * np.exp(-t / 0.031)
    x += 0.28 * airflow(rng, len(t), 1330, 9600) * np.exp(-t / 0.011)
    for start, pitch, gain in [(0.055, 520, 0.084), (0.123, 883, 0.039), (0.153, 646, 0.042)]:
        u = np.maximum(0, t - start)
        x += gain * np.sin(TAU * pitch * u) * np.exp(-u / 0.078)
    dry = np.tanh(x * 1.65)
    impact = dry.copy()
    for delay, gain in [(0.032, 0.19), (0.056, 0.13), (0.084, 0.11), (0.155, 0.07)]:
        lag = round(SR * delay)
        impact[lag:] += dry[:-lag] * gain
    impact -= np.mean(impact)
    impact[:25] *= np.linspace(0, 1, 25)
    impact[-2400:] *= np.linspace(1, 0, 2400)
    return impact * (0.92 / np.max(abs(impact)))


def write(path, samples):
    peak = np.max(np.abs(samples))
    if not np.isfinite(samples).all() or not (0 < peak < 1):
        raise ValueError(f"Invalid level for {path}")
    channels = 1 if samples.ndim == 1 else samples.shape[1]
    pcm = np.rint(samples * 32767).astype("<i2")
    with wave.open(str(path), "wb") as stream:
        stream.setparams((channels, 2, SR, len(samples), "NONE", "not compressed"))
        stream.writeframes(pcm.tobytes())
    print(f"{path.name} {len(samples)/SR:.2f}s {channels}ch {20*np.log10(rms(samples)):.2f} dB RMS {peak:.4f} peak")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=DEFAULT)
    folder = parser.parse_args().output
    folder.mkdir(exist_ok=True, parents=True)
    write(folder / "lab_air.wav", lab_air())
    write(folder / "slam.wav", slam())
