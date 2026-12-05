# Changelog

## [1.2.0] - 2026-12-05
### Fixed
- Reset `HistogramAxes.YDir = 'normal'` when switching back from `FFT` (`imagesc`) to `Histogram`.
- Fixed `sprintf` escape (`\\cdot`) and real-valued slider format (`%+g`) in `FormulaLabel`.
- Added 4-channel RGBA image support (strips alpha channel) and a 40 MP resolution bound in `loadImageFile`.

### Changed
- Moved legacy unmaintained `SmartPixelProcessor.m` and `SmartPixelProcessor.mlapp` out of `src/` into `legacy/`.
- Added Python reference & SVG asset checks alongside MATLAB R2024a tests in `.github/workflows/matlab.yml`.
- Synchronized `README.md` Mermaid diagrams and repository documentation with current filters, FFT, and PSNR/SSIM features.

### Added
- Unit tests in `tests/test_SmartPixelProcessor.m` for `FFT -> Histogram` axis direction and RGBA PNG loading.
- `SECURITY.md` and `CHANGELOG.md`.
