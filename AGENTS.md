# Engineering Agent Standard v1.0

## Scope and change control
- These instructions apply throughout this repository; read any more-specific AGENTS.md before editing its subtree. Follow explicit owner authorization and higher-priority instructions.
- Read README, relevant engineering docs, existing tests and CI before changing code. Identify the base commit, affected files, assumptions and risks; make the smallest justified change.
- Work only on an explicitly approved development branch. Never change the default or production branch, merge, enable auto-merge, release, deploy, publish, change access, connect services, or edit another repository without separate explicit owner approval.
- Before creating a branch, pushing or opening a PR, inspect workflow triggers, deployment configuration and known hosting integrations. If a connected host's branch/preview policy is unknown or an unintended deployment is possible, stop and report the blocker; do not alter deployment settings.
- Never commit credentials, private data, local configuration, or generated secrets. Use synthetic fixtures and least privilege. Do not run unreviewed scripts or weaken security or tests to obtain a passing result.
- Preserve existing licenses, attribution, documented limitations, and verified historical results. Do not invent performance measurements, hardware validation, academic credentials, or test outcomes.

## Quality gate
- Validate equations, units, assumptions, ranges, boundary conditions and numerical tolerances wherever applicable. Add focused regression tests for changed behavior; preserve backward compatibility unless approved.
- Run the relevant commands below and the repository's CI-equivalent checks. Distinguish passed, failed, skipped and not run; record actual commands and environment. Never claim success from inspection alone.
- Inspect the final diff for scope, secrets, unintended generated files, documentation accuracy and deployment risk. Use a draft PR for owner review, with base/head SHA, summary, validation evidence, known limitations and rollback instructions. Do not merge it.
- Do not treat this file as a security enforcement mechanism: branch rules, CI and deployment controls remain independent.

## Image-processing guidance
- MATLAB R2024a + Image Processing Toolbox. Maintained app: src/SmartPixelProcessorApp.m, launched with `addpath('src'); app = SmartPixelProcessorApp();`. Legacy .mlapp is historical; do not imply synchronization or overwrite it.
- Preserve input image class, dimensions and channel semantics; document intensity scaling and clipping, grayscale coefficients, border behavior and algorithm assumptions. Test constant images, impulses, synthetic edges, RGB/grayscale, small images and extreme slider inputs.
- Separate pure processing logic from UI callbacks. Keep original image immutable during transformations; ensure export corresponds to the processed result.
- MATLAB CI: follow .github/workflows/matlab.yml, R2024a with Image_Processing_Toolbox and Xvfb for UI. Local MATLAB: `addpath('src'); results = runtests('tests'); assertSuccess(results);`. Include the filter, quality, spectrum and application tests.
- Distinguish objective numerical metrics from subjective image quality; use deterministic inputs and report tolerances. Do not claim MATLAB execution if only static review was possible.
