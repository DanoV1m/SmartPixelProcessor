# SmartPixelProcessor

[![MATLAB CI](https://github.com/DanoV1m/SmartPixelProcessor/actions/workflows/matlab.yml/badge.svg)](https://github.com/DanoV1m/SmartPixelProcessor/actions/workflows/matlab.yml)
![MATLAB](https://img.shields.io/badge/MATLAB-R2024a-blue.svg?logo=mathworks)
![Image Processing](https://img.shields.io/badge/Image_Processing-Toolbox-orange.svg)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

A MATLAB workbench for comparing an image before and after contrast, brightness, ITU-R BT.601 grayscale, spatial filtering (`Gaussian`, `Median`, `Sharpen`), and edge detection (`Canny`, `Sobel`) — with live histograms, centered 2D FFT spectrum, and full-reference `PSNR` / `SSIM` metrics.

[Quick Start](#quick-start) · [Workspace Screenshot](docs/assets/hero-screenshot.png) · [Offline Browser Lab](#interactive-image-lab) · [Research Evidence](docs/RESEARCH_EVIDENCE.md)

---

## Quick Start

Open the cloned repository folder in MATLAB **R2024a with Image Processing Toolbox** and run:

```matlab
addpath('src');
app = SmartPixelProcessorApp();
```

### 60-Second Reproducible Example

```matlab
ramp = repmat(uint8(0:255), 64, 1);
sample = [tempname, '.png'];
imwrite(ramp, sample);
app.resetControls();
app.BrightnessSlider.Value = 20;
app.ContrastSlider.Value = 25;
app.loadImageFile(sample);
Y = app.processImage(ramp);
disp(Y(1, [1 65 129 193 256]))
delete(sample);
```

Expected pixels: `20  116  212  255  255` (gain `1.5`, offset `+20`, 99 of 256 levels clipped to `255`).  
**No MATLAB?** Run `python examples/verify_ramp.py` (Python 3, zero external packages).

---

## Before and After

<img src="docs/assets/tone-ramp-comparison.svg" alt="Before: a grayscale ramp from 0 to 255. After: the ramp starts at 20, brightens faster and flattens at white across 99 input levels." width="640">

Reproduce this synthetic reference with `python examples/render_ramp_comparison.py`.

---

## Interactive Image Lab

The standalone [`examples/smartpixel-image-lab.html`](examples/smartpixel-image-lab.html) file runs offline in any browser (strict SHA-256 `Content-Security-Policy`, zero network requests) and reproduces the linear brightness/contrast transform and clipping histogram.

---

## Core Capabilities

| Module / Control | Function | Details |
| :--- | :--- | :--- |
| **Linear Transform** | `applyLinearTransform`, `clipImage` | $I_{\text{out}} = \text{clip}((1 + \frac{\text{contrast}}{50}) I_{\text{in}} + \text{brightness}, 0, 255)$ |
| **Grayscale** | `convertToGrayscale` | ITU-R BT.601 luminance: $0.299R + 0.587G + 0.114B$ |
| **Spatial Filtering** | `src/pixelFilter.m` | `None`, `Gaussian` ($\sigma=1$), `Median` ($3\times 3$ per-channel), `Sharpen` (`imsharpen`) |
| **Edge Detection** | `detectEdges` | `Canny` or `Sobel` binary `uint8` (`0`/`255`) output |
| **Spectrum Analysis** | `src/pixelSpectrum.m` | Centered log-magnitude 2D FFT: $\log(1 + |\text{fftshift}(\text{fft2}(I))|)$ |
| **Quality Metrics** | `src/pixelQuality.m` | `PSNR` (dB) and mean per-channel `SSIM` when dimensions match |

---

## Architecture & Pipeline

```mermaid
%%{init: {'theme': 'dark'}}%%
flowchart LR
    Load["Load Image (PNG/JPG/TIFF/BMP, RGBA->RGB)"] --> Gray{"Grayscale?"}
    Gray -->|On| BT601["BT.601 Grayscale"]
    Gray -->|Off| Linear["Linear Transform c*I + b"]
    BT601 --> Linear
    Linear --> Clip["Clip [0, 255] uint8"]
    Clip --> Filter["pixelFilter (None/Gaussian/Median/Sharpen)"]
    Filter --> Edge{"Edge Detection?"}
    Edge -->|On| Edges["Canny / Sobel"]
    Edge -->|Off| Display["Display + Histogram / pixelSpectrum + pixelQuality"]
    Edges --> Display
```

### Repository Structure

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

---

## Validation

- **MATLAB R2024a:** `addpath('src'); runtests('tests')`
- **Python Reference & Assets:** `python -m unittest discover -s tests -p "test_*.py" -v`

---

**Author:** Idan Vimenetz — B.Sc. Student in Electrical & Electronics Engineering
