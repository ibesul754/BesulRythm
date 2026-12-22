"""Optional offline audit of the bundled chart. Requires ffmpeg, ffprobe, NumPy and SciPy."""
import json
from pathlib import Path
import subprocess

import numpy as np
from scipy.signal import find_peaks


def decode(path, rate):
    raw = subprocess.check_output([
        "ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(rate), "-f", "f32le", "-"
    ])
    return np.frombuffer(raw, dtype="<f4")


def spectrum(signal):
    # 64 ms Hann windows at a 5 ms hop. Process in chunks to bound memory.
    frames = np.lib.stride_tricks.sliding_window_view(signal, 1024)[::80]
    previous = np.zeros(513)
    blocks = []
    for i in range(0, len(frames), 512):
        mag = np.abs(np.fft.rfft(frames[i:i+512] * np.hanning(1024)))
        log_power = np.log1p(6 * mag)
        delta = np.diff(log_power, axis=0, prepend=previous[None, :])
        blocks.append(np.maximum(0, delta).sum(axis=1))
        previous = log_power[-1]
    flux = np.concatenate(blocks)
    peaks = find_peaks(flux, distance=17, prominence=np.percentile(flux, 70))[0]
    return peaks * .005 + .032 + .009, flux[peaks]


def tempo(times, weights):
    # Weighted circular concentration of transients on each candidate 16th-note grid.
    candidates = np.arange(8000, 17000) / 100
    powers = []
    for start in range(0, len(candidates), 200):
        phases = np.outer(candidates[start:start+200] / 15, times)
        powers.extend(abs((np.exp(2j*np.pi*phases)*weights).sum(axis=1))/weights.sum())
    return candidates[np.argmax(powers)], max(powers)


def rms(segment):
    return 10 * np.log10(max(1e-12, np.mean(segment**2)))


def main():
    root = Path(__file__).resolve().parents[1]
    chart = json.loads((root / "beatmaps/stage_12_custom.json").read_text())
    path = root / chart["audio_path"].removeprefix("res://")
    info = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_format", "-show_streams", "-of", "json", path
    ]))
    hz = int(info["streams"][0]["sample_rate"])
    length = len(decode(path, hz))/hz
    print(f"Container {info['format']['duration']} s | Decoded {length:.9f} s | {hz} Hz")
    signal = decode(path, 16000)
    times, weights = spectrum(signal)
    bpm, strength = tempo(times, weights)
    origin = -chart["offset_ms"] / 1000
    print(f"{len(times)} peaks | {bpm:.2f} BPM | sixteenth concentration {strength:.4f}")
    loudness = [rms(signal[i:i+16000]) for i in range(0,len(signal)-15999,16000)]
    print(f"Loudest full second {np.argmax(loudness)} s at {max(loudness):.3f} dBFS")
    print("Chapter             Start       End     dBFS   Peaks   Notes  Chords")
    chapters = chart["phases"]
    for idx, part in enumerate(chapters):
        start = origin+part["beat"]*60/bpm
        end = length if idx+1==len(chapters) else origin+chapters[idx+1]["beat"]*60/bpm
        level = rms(signal[round(16000*start):round(16000*end)])
        peaks = np.count_nonzero((times>=start)&(times<end))
        notes = [n for n in chart["events"] if start<=origin+n["beat"]*60/bpm<end]
        chords = sum(n["type"]=="chord" for n in notes)
        print(f"{part['name']:16s} {start:8.3f}  {end:8.3f} {level:8.3f}  {peaks:5}   {len(notes):5}   {chords:5}")


if __name__ == "__main__":
    main()
