# Filter Comparison Lab

Open this separate MATLAB workspace from the repository root, using MATLAB R2024a with Image Processing Toolbox:

```matlab
addpath('src');
lab = SmartPixelFilterLab();
```

1. Start with the built-in sample, or load one clean grayscale or RGB reference image.
2. Choose **Salt and pepper** (percent of affected pixels) or **Gaussian** (standard deviation in 8-bit intensity levels). The random seed reproduces the noise pattern.
3. Inspect the clean reference, the single noisy input shared by both filters, Gaussian smoothing (sigma 1) and median filtering (3 × 3).

The table measures all three outputs against the clean reference, not against the noisy input. **PSNR gain** is the change in PSNR over the unfiltered noisy baseline; it can be negative. SSIM is the mean of channel-wise SSIM for RGB. Inspect edges and textures alongside the scores. An advantage in one trial does not establish a universal winner.

Files are processed locally. The load dialog works with one image at a time. A long edge over 720 pixels is reduced for the experiment and the app reports the actual dimensions. Results refer to that working reference; this lab does not alter or overwrite the source file.

For a scriptable experiment, call `pixelFilterStudy(reference, 'impulse', 12, 71)`. The return value includes the noisy input, both filtered outputs and a three-row PSNR/SSIM matrix (noisy input, Gaussian, median). Use `'gaussian'` for the other noise model.
