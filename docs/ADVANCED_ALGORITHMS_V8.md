# V8 advanced image research candidate

Headless APIs pixelAdvanced and pixelCompareAdvanced. Adaptive local Wiener filter uses specified noise variance in squared uint8 intensity units; Otsu produces a binary uint8 mask and defines constant images as empty foreground. Regularized circular deconvolution uses a known normalized nonnegative PSF, with Fourier-domain estimator conj(H)/(abs(H)^2+lambda); no blind restoration or guarantee of improvement. Comparison uses identical degraded inputs, MSE/PSNR/SSIM and warmed three-repeat median timing. Limits: 3 million channel samples, bounded windows and PSF sizes. Existing GUI and default processing unchanged; integration and final CI verification remain. No production changes.

## UI integration
Advanced research button opens a standalone synthetic-fixture laboratory with three experiments, input/reference/result images, metric tables and warmed timing. Noise uses a local seed; restoration uses a known 5x5 circular box PSF. Segmentation reports foreground fraction, not accuracy. The lab does not mutate the loaded image or existing controls. UI regression exercises all three modes and logs comparison timings. Pending fresh CI.
