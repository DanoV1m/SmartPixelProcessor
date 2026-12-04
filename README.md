# SmartPixelProcessor

![MATLAB](https://img.shields.io/badge/MATLAB-R2024a-blue.svg?style=for-the-badge&logo=mathworks)
![License](https://img.shields.io/badge/License-MIT-green.svg?style=for-the-badge)
![Image Processing](https://img.shields.io/badge/Image_Processing-Toolbox-orange.svg?style=for-the-badge)

A MATLAB workbench for comparing an image before and after contrast, grayscale, spatial filters and edge detection. Inspect the result with histograms, an FFT view and full-reference similarity metrics.

**[Launch the MATLAB app](#quick-start)** · [View the MATLAB workspace](docs/assets/hero-screenshot.png) · [Try the optional browser demo](#interactive-image-lab) · [Read the measured research case](docs/RESEARCH_EVIDENCE.md)

## Quick start

Open the cloned repository folder in MATLAB **R2024a with Image Processing Toolbox**. In the Command Window, run:

```matlab
addpath('src');
app = SmartPixelProcessorApp();
```

This is the maintained entry point. `src/SmartPixelProcessor.m` and the `.mlapp` are historical snapshots; do not launch them for the current features or use them as a second setup path.

## Try a 60-second example

**In MATLAB:** After launching the app, use a small grayscale ramp with known input values. It requires no image download. The file is written to your temporary directory, not the project:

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

Expected pixels: `20  116  212  255  255`. The app scales intensities by 1.5, adds 20, then clips to the 8-bit range. Of the 256 input levels, 99 exceed 255 before clipping (about 38.7%). The controls and loaded ramp remain in the app. For a visual comparison, load any image you have permission to use, and drag either slider to watch the processed image, histogram, and FFT update together.

**No MATLAB?** From the repository root, run `python examples/verify_ramp.py` (Python 3, no extra packages). It reproduces the five reference pixels and clipping count above. It does not exercise the MATLAB application.

## Before and after

<img src="docs/assets/tone-ramp-comparison.svg" alt="Before: a grayscale ramp from 0 to 255. After: the ramp starts at 20, brightens faster and flattens at white across 99 input levels." width="640">

**Settings:** brightness +20 and contrast 25 (gain 1.5). Of 256 input levels, 99 exceed 255 before clipping. The graphic is a synthetic reference, not a capture of a MATLAB run.

Reproduce it with `python examples/render_ramp_comparison.py` (Python 3, no added packages). [View the MATLAB workspace](docs/assets/hero-screenshot.png).

## Interactive Image Lab

**Optional companion demo.** The full image-processing app runs in MATLAB. This sample illustrates one operation using a gray ramp and a synthetic dusk scene. Move brightness or contrast to see how the histogram shifts and how many inputs clip to black or white.

1. Open [`smartpixel-image-lab.html`](examples/smartpixel-image-lab.html) in GitHub and choose **Download raw file**.
2. Open it in a browser. Select **Reference** to reproduce the README example (+20 brightness, +25 contrast) or try **Crush shadows** to see the opposite effect.

This standalone file works offline, with no MATLAB, dependencies, or account. It reproduces the desktop app's grayscale brightness/contrast transform, not its other filters or analyses.

##  Features

- ** Universal Image Loading**: Load any RGB or grayscale image using a simple UI.
- ** ITU-R BT.601 Grayscale**: High-quality grayscale conversion with a dedicated toggle.
- ** Brightness & Contrast**: Granular control with real-time sliders and formula feedback.
- ** Clip-Safe Processing**: Automatically bounds transformed pixel values to the valid `[0,255]` range.
- ** Edge Detection**: Choose between Canny or Sobel edge detection in real time.
- ** Side-by-Side Comparison**: Display original and processed images concurrently for instant feedback.
- ** Live analysis**: Keep the original/processed histogram and the processed FFT visible together.
- ** Export**: Save your processed output as a standard high-quality image file.

---

## 🎮 User Guide

### Getting Started
1. Open MATLAB and navigate to the project directory.
2. Launch the application (see [Quick start](#quick-start)).
3. On a wide window, the processed and original images are above the histogram and FFT. In narrow windows the four panels stack instead of hiding analyses behind a selector.

### Load an Image
- Click the **Load** button.
- Select any supported image file (`PNG`, `JPG`, `TIFF`, or `BMP`).
- The original stays fixed for comparison. The processed image, histogram and FFT refresh together.

### Adjusting Controls
- **Brightness**: Drag the slider to add an offset to each pixel. Move right to brighten, left to darken.
- **Contrast**: Drag the slider to scale the intensity range. Both sliders update a bounded preview during movement and apply the full-resolution result when released.
- **Grayscale**: Toggle the switch to convert RGB channels to grayscale.
- **Edge Detection**: Toggle on to view the extracted edges of the image as a binary map.
- **Edge Method**: Swap between **Canny** (for cleaner, noise-resistant edges) and **Sobel** (for simple gradient boundaries).

### Histogram Interpretation
- The dashed line shows the original; the solid line shows the processed image. Each line shows the share of intensity samples so the input and output remain comparable.
- A grayscale image contributes one sample per pixel; a color image contributes one sample per channel.
- **Narrow peaks** indicate low contrast (limited tonal range).
- **Wide spreads** represent high contrast.
- **Spikes at the edges** (0 or 255) indicate clipping in shadows or highlights.

### Saving Results & Resetting
- **Save Image**: Writes the last applied full-resolution image, not an in-progress preview.
- **Reset**: Click **Reset** to return all sliders to zero and disable active switches.

### Tips & Tricks
- When dealing with low-contrast images, convert to **Grayscale** and increase the **Contrast** slightly before enabling **Edge Detection** to get cleaner outlines.
- If the output is too dark, increase the **Brightness** slider first before applying **Contrast**.

---

## 🧮 Mathematical Foundations & Algorithms

The image processing engine implements the following mathematical operations:

### 1. Grayscale Conversion (ITU-R BT.601)
The app uses the ITU-R BT.601 weighted formula to convert RGB pixel values to grayscale, matching human visual perception of luminance:

$$
I_{\text{gray}} = 0.299 \cdot R + 0.587 \cdot G + 0.114 \cdot B
$$

*Note: The green channel receives the highest weighting because the human eye is most sensitive to green wavelengths.*

### 2. Linear Contrast & Brightness Transform
The linear pixel transform scales and shifts the intensity values:

$$
I_{\text{out}} = c \cdot I_{\text{in}} + b
$$

Where:
- $b$ is the brightness offset controlled by the slider (range: $[-100, 100]$).
- $c$ is the contrast multiplier computed from the slider value:

$$
c = 1 + \frac{\text{contrast}}{50}
$$

### 3. Clip-Safe Intensity Boundary
To ensure that computed intensities do not overflow or underflow standard 8-bit image formats, the values are clipped:

$$
I_{\text{clip}} = \min\left(\max\left(I_{\text{out}}, 0\right), 255\right)
$$

### 4. Edge Detection & Gradient Math
- **Canny**: Applies a multi-stage process (Gaussian smoothing, Sobel gradients, non-maximum suppression, and hysteresis thresholding) to yield clean, single-pixel-wide binary edges.
- **Sobel**: Computes the approximate gradient magnitude using 3x3 convolution kernels.

The gradient magnitude is calculated as:

$$
\nabla I = \sqrt{G_x^2 + G_y^2}
$$

Where the derivative filters $G_x$ and $G_y$ are defined as:

$$
G_x = \begin{bmatrix} -1 & 0 & 1 \\ -2 & 0 & 2 \\ -1 & 0 & 1 \end{bmatrix}, \quad G_y = \begin{bmatrix} -1 & -2 & -1 \\ 0 & 0 & 0 \\ 1 & 2 & 1 \end{bmatrix}
$$

---

## 🏗️ Architecture & Design

### Class Hierarchy
```mermaid
classDiagram
    class AppBase
    class SmartPixelProcessorApp {
        +OriginalImage
        +ProcessedImage
        +UIFigure
        +OriginalImageAxes
        +ProcessedImageAxes
        +HistogramAxes
        +SpectrumAxes
        +BrightnessSlider
        +ContrastSlider
        +GrayscaleSwitch
        +EdgeDetectionSwitch
        +EdgeMethodDropDown
        +LoadButton
        +SaveButton
        +ResetButton
        +StatusLabel
        +FormulaLabel
        +processImage(inputImage)
        -startupFcn()
        -updateImageAndDisplay()
        -convertToGrayscale()
        -applyLinearTransform()
        -clipImage()
        -detectEdges()
        -renderFrame()
        -updateFormula()
        -onParameterChanged()
        -onLoadButtonPushed()
        -onSaveButtonPushed()
        -onResetButtonPushed()
    }
    AppBase <|-- SmartPixelProcessorApp
```
### Unified Architecture & Data Pipeline
```mermaid
flowchart TD
    subgraph UI ["User Interface (UI Layout)"]
        LoadBtn[Load Button]
        SaveBtn[Save Button]
        ResetBtn[Reset Button]
        B_Slider[Brightness Slider]
        C_Slider[Contrast Slider]
        G_Switch[Grayscale Switch]
        E_Switch[Edge Detection Switch]
        E_Method[Edge Method DropDown]
        O_Axes[Original Image Axes]
        P_Axes[Processed Image Axes]
        H_Axes[Histogram Axes]
        F_Axes[FFT Axes]
    end

    subgraph Pipeline ["Processing Pipeline"]
        LoadBtn -->|Trigger Click| LoadOp([Load Image from Disk])
        LoadOp -->|Write Buffer| OriginalImage[(OriginalImage Buffer)]
        OriginalImage -->|Render| O_Axes

        OriginalImage -->|Process Step 1| GrayCheck{Grayscale Active?}
        G_Switch -->|Toggle State| GrayCheck
        
        GrayCheck -->|Yes| GrayConv[ITU-R BT.601 Grayscale Conversion]
        GrayCheck -->|No| LinearTrans[Linear Transform: c*I + b]
        GrayConv --> LinearTrans
        
        B_Slider & C_Slider -->|Value Changes| LinearTrans
        
        LinearTrans --> Clip[Clipping to 0..255]
        Clip --> EdgeCheck{Edge Switch Active?}
        E_Switch & E_Method -->|Toggle State / Method| EdgeCheck
        
        EdgeCheck -->|Yes| EdgeOp[Edge Operator: Canny / Sobel]
        EdgeCheck -->|No| DisplayOp([Display Processed Image])
        
        EdgeOp --> DisplayOp
        DisplayOp -->|Write Buffer| ProcessedImage[(ProcessedImage Buffer)]
        ProcessedImage -->|Render| P_Axes
        
        ProcessedImage -->|Calculate| HistOp[Update Histogram]
        HistOp -->|Render| H_Axes
        ProcessedImage -->|Compute spectrum| F_Axes
        
        SaveBtn -->|Trigger Click| SaveOp([Save Processed Image to Disk])
        ProcessedImage --> SaveOp
        
        ResetBtn -->|Trigger Click| ResetOp([Reset Parameters to Default])
        ResetOp -->|Reset UI State| B_Slider & C_Slider & G_Switch & E_Switch
    end
```

### Memory & Performance Management
- **Buffers**: The app maintains exactly two persistent image matrices in memory: `OriginalImage` and `ProcessedImage` to minimize footprint.
- **On-Demand Transforms**: All operations are executed sequentially on demand to avoid spawning large temporary arrays.
- **DataType Consistency**: The `clipImage` function casts computed doubles back to `uint8` matrices to keep data structures compact.

---

## 🎛️ Controls Reference

| Control | Purpose | Mathematical Effect / Range |
|---|---|---|
|  **Brightness Slider** | Adds an offset `b` to every pixel | Range: `-100` to `100` |
|  **Contrast Slider** | Scales pixel values by `c = 1 + contrast/50` | Range: `-50` to `50` |
|  **Grayscale Switch** | Converts RGB to grayscale | Uses `0.299R + 0.587G + 0.114B` |
|  **Spatial filter** | Applies filtering after clipping | None, Gaussian, Median, or Sharpen |
|  **Live plots** | Histogram and FFT shown together | Dashed original vs. solid processed for the histogram |
|  **Edge Detection Switch** | Enables edge extraction | Applies post-clip edge masking |
|  **Edge Method Dropdown** | Selects Canny or Sobel | Swaps underlying filter kernel |
|  **Load Button** | Loads a new image | Supports `PNG`, `JPG`, `TIFF`, `BMP` |
|  **Save Button** | Saves the processed result | Writes matrix to file |
|  **Reset Button** | Resets controls and state | `b=0`, `c=1`, all toggles off |
|  **Status Label** | Displays application state | Event-driven text updates |
|  **Formula Label** | Shows active linear transform | Displays active `c` and `b` values |

---

## 💻 Tech Stack

- **MATLAB App Designer** / `matlab.apps.AppBase`
- **Core MATLAB Image Processing Toolbox** functions
- Built-in algorithms: `edge`, `rgb2gray`, `im2uint8`, `imshow`, `histcounts`, `fft2`
- **GitHub Actions** for Continuous Integration (CI)

---

## 📂 Repository Contents

- `src/` — Folder containing main App Designer application source files (`SmartPixelProcessorApp.m`, with historical snapshots kept separately by filename)
- `docs/` — Folder containing screenshots and assets
- `tests/test_SmartPixelProcessor.m` — Comprehensive MATLAB unit tests
- `examples/verify_ramp.py` — Reproducible 8-bit ramp calculation, no MATLAB required
- `examples/demo_script.m` — MATLAB demonstration that opens the app and writes example outputs
- `.github/workflows/matlab.yml` — CI pipeline configuration
- `CONTRIBUTING.md` — Guidelines for community contributions
- `LICENSE` — MIT license details
- `.gitignore` — Standard MATLAB ignore patterns

## Validation
Run `addpath('src'); runtests('tests')` in MATLAB R2024a with Image Processing Toolbox. [MATLAB CI for main commit `dd12c5e`](https://github.com/DanoV1m/SmartPixelProcessor/actions/runs/46306299323) passed in R2024a. This run validates that commit, not a later change. Independent exploratory segmentation evidence is documented separately. To check the portable example and research figure without MATLAB, run `python -m unittest discover -s tests -p test_ramp_reference.py`.

### Spatial filters
The maintained app supports Gaussian smoothing (sigma 1), 3-by-3 median filtering and unsharp masking. Filters run after intensity clipping and before optional edge detection. `pixelFilter` and `pixelSpectrum` are callable independently of the UI. The legacy App Designer file is not synchronized.

### Frequency analysis and similarity metrics
The histogram and centered log-magnitude FFT both stay visible. The FFT uses a working sample capped at 480 pixels on the longer side; that cap does not affect the saved image. PSNR and SSIM update when the slider is released. PSNR and mean per-channel SSIM compare same-size uint8 images against the loaded original; they are similarity measures, not proof that filtering improves quality. Grayscale conversion of RGB or edge extraction changing dimensions makes the direct comparison unavailable.
