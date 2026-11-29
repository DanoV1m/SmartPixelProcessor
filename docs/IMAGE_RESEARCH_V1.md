# Digital Image Processing Laboratory — V1 development candidate

Baseline dd12c5e3a69fb9eaddec3cfcd877323307321c18. Branch upgrade/image-research-v1. Maintained MATLAB class only; legacy MLAPP untouched. Not a release.

Headless pipeline validates uint8 grayscale/RGB and limits 16 million channel samples. Single-frame metadata preflight conservatively limits width*height*3; post-decode validation is not a sandbox or guarantee of temporary allocation. Processing order preserved. Radial frequency Gaussian H=exp(-(fx^2+fy^2)/(2fc^2)), cycles/pixel, unit DC gain, gain exp(-1/2) at fc. Periodic DFT boundaries differ from spatial Gaussian with replicated edges. RGB channels independent; floating result before uint8 rounding/clipping. UI cutoff fixed at 0.08.

Ten new MATLAB test methods include an explicit DFT matrix oracle, DC and checkerboard, round trip, RGB independence, quantization and input checks. Local Python reference passed three methods, 18 seeded odd/even/rectangular comparisons; this does not execute MATLAB. MATLAB R2024a CI must run on this integrated commit. Further work: parameterized controls, morphology, histogram equalization, noise experiments and memory/performance profiling.

Safety: owner reviewed Vercel, Netlify, CircleCI, webhooks and apps. No identified deployment for this new branch in inspected accounts. GitHub Pages off, existing workflow tests only. No main, hosting or permissions changes; no PR or release.

## V2 image research extension
V1 commit 3ea8e03 passed MATLAB run 46305742359 (24 passed, zero failed/incomplete). New complementary Gaussian high-pass uses 1-H; raw signed floating-point detail is separate from the uint8 offset-128 visualization (which can clip). UI cutoff is selectable in cycles/pixel. Opening and closing use flat 3x3 grayscale morphology independently per channel; color shifts are possible. Equalization and CLAHE explicitly convert RGB to gray; CLAHE needs at least 8 pixels per dimension. Metrics add MSE, RMSE and MAE; displayed PSNR/SSIM remain full-reference, not perceptual certification, and cross-dimensional comparisons are omitted. Eight new MATLAB methods test complementary reconstruction, DC, morphology, equalization and analytic metrics. Fresh CI required; no deployment.
