# Security Policy

## Reporting a Vulnerability

If you identify a security issue in the MATLAB application, Python verification scripts, or the offline browser lab (`examples/smartpixel-image-lab.html`):

1. **Do not** open a public issue with exploit details.
2. Report it privately via GitHub Security Advisories or contact the maintainer directly.

## Security Design Controls

- **Image Resolution Bound:** `SmartPixelProcessorApp.loadImageFile` checks image dimensions via `imfinfo` and rejects images exceeding `40,000,000` pixels to prevent unbounded memory allocation.
- **Browser Demo Hardening:** `examples/smartpixel-image-lab.html` enforces a strict `Content-Security-Policy` (`default-src 'none'; base-uri 'none'; form-action 'none'`) with SHA-256 hashes for all inline styles and scripts and performs zero network requests.
