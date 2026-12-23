"""Reproduce Update 4 timing and loudness checks from actual, gapless decodes.

Run from the project root. Requires ffmpeg, numpy and scipy. Does not edit charts.
"""
import json
from pathlib import Path
import subprocess
import numpy as np
from scipy.signal import find_peaks

RATE = 16000

def decode(path):
    data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", path, "-ar", str(RATE),
                                    "-ac", "1", "-f", "f32le", "-"])
    return np.frombuffer(data, dtype="<f4")


def analyze(y):
    # Positive spectral flux, 40 ms Hann window and a 2 ms step.
    windows = np.lib.stride_tricks.sliding_window_view(y,640)[::32]
    flux, low = [], []
    last = np.zeros((1,321))
    for i in range(0,len(windows),1024):
        mag = abs(np.fft.rfft(windows[i:i+1024] * np.hanning(640)))
        low.extend(np.linalg.norm(mag[:,1:6],axis=1))
        log = np.log1p(6*mag)
        flux.extend(np.maximum(0,np.diff(log,axis=0,prepend=last)).sum(axis=1))
        last = log[-1:]
    flux = np.asarray(flux)
    peaks = find_peaks(flux,distance=33,prominence=np.percentile(flux,67))[0]
    def strongest(x):
        spectrum = abs(np.fft.rfft(x,2000000))
        k = find_peaks(spectrum,distance=110)[0]
        k = k[(k>5000)&(k<22500)]
        return [round(float(j)*.015,3) for j in sorted(k,key=lambda i:-spectrum[i])[:5]]
    return peaks*.002+.020, strongest(flux), strongest(low)


def report(d):
    y = decode(d['audio_path'][6:])
    times, broad, bass = analyze(y)
    t0, h = -d['offset_ms']/1000, 60/d['bpm']
    print('##',d['title']+'\n')
    print(f"Decoded {len(y)/RATE:.6f} s at 16 kHz. Grid {d['bpm']} BPM. Chart zero {t0:.6f} s.\n")
    print("Strongest full-band rates in pulses per minute",', '.join(map(str,broad)),end='. ')
    print("Bass rates",', '.join(map(str,bass)),end='.\n\n')
    hits = []
    for e in d['events']:
        if e['type'] in ['call','telegraph','feint','phase_change']:
            continue
        hits.append(e['beat'])
        if e['type'] in ('double','hold'):
            hits.append(e['beat']+e.get('duration',e.get('spacing',.5)))
    notes = np.array(hits)
    assert max(abs(notes*4-np.round(notes*4)))<1e-6
    hits = notes*h+t0
    assert min(np.diff(hits))>.14 and hits[-1]+.135<len(y)/RATE
    print(f"{len(hits)} scored instants. Last at {hits[-1]:.3f} s. Minimum spacing {np.diff(hits).min()*1000:.1f} ms.\n")
    print("| Section | Start (s) | Mean dBFS | Onsets | Judgments |")
    print("|---|---:|---:|---:|---:|")
    chapters=d['phases']
    for j,chapter in enumerate(chapters):
        a = t0+chapter['beat']*h
        end = t0+chapters[j+1]['beat']*h if j+1<len(chapters) else len(y)/RATE
        v=y[round(a*RATE):round(end*RATE)]
        print(f"| {chapter['name']} | {a:.3f} | {10*np.log10(np.mean(v*v)):.2f} | {np.sum((times>=a)&(times<end))} | {np.sum((hits>=a)&(hits<end))} |")
    print()

if __name__ == "__main__":
    print("# Soundtrack timing audit\n")
    print("Run `python3 tools/audit_soundtracks.py` to reproduce. Section titles and bar decisions are authored. RMS levels and onset counts are measured on the final MP3s. Subdivisions, syncopation and half-time bass explain peaks at multiples of the selected tempo. Silence is included. Godot uses the source sample rate and its end times can differ from the resampled analysis by one sample.\n")
    for path in sorted(Path('beatmaps').glob('*.json')):
        data=json.loads(path.read_text())
        if data['audio_path'].endswith('.mp3'):
            report(data)
