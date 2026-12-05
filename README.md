<div align="center">

# SmartPixelProcessor

**Interactive MATLAB R2024a image-processing workbench with real-time spatial filtering, 2D FFT spectrum analysis, `PSNR`/`SSIM` telemetry, and an offline CSP-hardened browser lab.**

[![MATLAB CI](https://github.com/DanoV1m/SmartPixelProcessor/actions/workflows/matlab.yml/badge.svg)](https://github.com/DanoV1m/SmartPixelProcessor/actions/workflows/matlab.yml)
![MATLAB](https://img.shields.io/badge/MATLAB-R2024a-blue?logo=mathworks&logoColor=white)
![Image Processing](https://img.shields.io/badge/Toolbox-Image_Processing-orange)
[![License: MIT](https://img.shields.io/badge/License-MIT-10B981.svg)](LICENSE)

[Quick Start](#quick-start) · [Capabilities](#core-capabilities) · [Architecture](#architecture--pipeline) · [Offline Browser Lab](#interactive-image-lab) · [Research Evidence](docs/RESEARCH_EVIDENCE.md)

<br>

<img src="docs/assets/hero-screenshot.png" alt="SmartPixelProcessor MATLAB App Workspace" width="780">

</div>

---

## Core Capabilities

| Module / Control | Function | Mathematical & Engineering Details |
| :--- | :--- | :--- |
| **Linear Transform** | `applyLinearTransform`, `clipImage` | $I_{\text{out}} = \text{clip}\left(\left(1 + \frac{\text{contrast}}{50}\right) I_{\text{in}} + \text{brightness},\; 0,\; 255\right)$ |
| **Grayscale** | `convertToGrayscale` | ITU-R BT.601 luminance: $0.299R + 0.587G + 0.114B$ |
| **Spatial Filtering** | `src/pixelFilter.m` | `None`, `Gaussian` ($\sigma = 1$), `Median` ($3 \times 3$ per-channel), `Sharpen` (`imsharpen`) |
| **Edge Detection** | `detectEdges` | `Canny` or `Sobel` binary `uint8` (`0` / `255`) output |
| **Spectrum Analysis** | `src/pixelSpectrum.m` | Centered log-magnitude 2D FFT: $\log\bigl(1 + \lvert \text{fftshift}(\text{fft2}(I)) \rvert\bigr)$ |
| **Quality Metrics** | `src/pixelQuality.m` | Full-reference `PSNR` (dB) and mean per-channel `SSIM` when dimensions match |
| **Image I/O Safety** | `loadImageFile` | Supports `PNG`/`JPG`/`TIFF`/`BMP`, strips Alpha (`RGBA` $\to$ `RGB`), enforces 40 MP bound |

---

## Verified Tone-Ramp Reference

<div align="center">

<img src="docs/assets/tone-ramp-comparison.svg" alt="Before: a grayscale ramp from 0 to 255. After: the ramp starts at 20, brightens faster and flattens at white across 99 input levels." width="680">

</div>

Settings: `+20` brightness and `+25` contrast (`gain = 1.5`), clipping 99 of 256 levels to `255`. Reproduce with `python examples/render_ramp_comparison.py` or `python examples/verify_ramp.py`.

---

## Architecture & Pipeline

```mermaid
%%{init: {'theme': 'dark'}}%%
flowchart TD
    A["Load Image (PNG / JPG / TIFF / BMP · RGBA→RGB · ≤40 MP)"] --> B{"Grayscale?"}
    B -->|On| C["ITU-R BT.601 Grayscale"]
    B -->|Off| D["Linear Transform c·I + b"]
    C --> D
    D --> E["Clip to uint8 [0, 255]"]
    E --> F["pixelFilter (None / Gaussian / Median / Sharpen)"]
    F --> G{"Edge Detection?"}
    G -->|On| H["Canny / Sobel Binary Map"]
    G -->|Off| I["Display + Histogram / pixelSpectrum + pixelQuality"]
    H --> I
```

<details>
<summary><strong>Repository Structure</strong></summary>

```text
SmartPixelProcessor/
├── src/
│   ├── SmartPixelProcessorApp.m   # Maintained App Designer application
│   ├── pixelFilter.m              # Standalone spatial filtering
│   ├── pixelQuality.m             # PSNR & mean per-channel SSIM
│   └── pixelSpectrum.m            # Centered log-magnitude 2D FFT
├── legacy/                        # Historical snapshots (SmartPixelProcessor.m, .mlapp)
├── tests/                         # MATLAB (*.m) & Python (*.py) regression suites
├── examples/                      # Offline HTML Image Lab, MATLAB demo & Python verifier
├── docs/                          # RESEARCH_EVIDENCE.md, assets & holdout CSV
├── SECURITY.md                    # Security policy & image-size limits
└── CHANGELOG.md                   # Release history
```

</details>

---

## Quick Start

```matlab
addpath('src');
app = SmartPixelProcessorApp();
```

<details>
<summary><strong>60-Second Reproducible MATLAB Example & Test Commands</strong></summary>

```matlab
ramp = repmat(uint8(0:255), 64, 1);
sample = [tempname, '.png'];
imwrite(ramp, sample);
app.resetControls();
app.BrightnessSlider.Value = 20;
app.ContrastSlider.Value = 25;
app.loadImageFile(sample);
Y = app.processImage(ramp);
disp(Y(1, [1 65 129 193 256]))   % Expected: 20  116  212  255  255
delete(sample);
```

Run all tests:

```bash
# MATLAB R2024a
addpath('src'); runtests('tests')

# Python reference & SVG asset checks (zero external dependencies)
python -m unittest discover -s tests -p "test_*.py" -v
```

</details>

## Interactive Image Lab

[`examples/smartpixel-image-lab.html`](examples/smartpixel-image-lab.html) is a standalone offline browser lab protected by a strict SHA-256 `Content-Security-Policy` (`default-src 'none'`, zero network requests) that mirrors the linear brightness/contrast transform and clipping histogram.

---

<div align="center">
<sub>Built by <strong>Idan Vimenetz</strong> — B.Sc. Student in Electrical & Electronics Engineering</sub>
</div>
