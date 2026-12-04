"""Reproduce the README's synthetic 8-bit ramp without MATLAB."""
import json

SAMPLE_INPUTS = (0, 64, 128, 192, 255)


def ramp_preview():
    # 2 * (1.5 * input + 20), avoiding floating-point rounding ambiguity.
    doubled = [3 * level + 40 for level in range(256)]
    output = [min(255, (value + 1) // 2) for value in doubled]
    clipped = sum(value > 510 for value in doubled)
    return output, clipped


def main():
    output, clipped = ramp_preview()
    report = {
        "input_samples": SAMPLE_INPUTS,
        "output_samples": [output[level] for level in SAMPLE_INPUTS],
        "clipped_levels": clipped,
        "total_levels": len(output),
    }
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
