# Reims H.264 conferencing for Intel Tahoe

A reproducible, experimental fallback for applications that request low-latency H.264 through VideoToolbox in an x86-64 macOS Tahoe VM. On our test system ordinary H.264 worked while the conferencing request failed with −12903. With the patched guest driver, Skydive registered the encoder on a normal launch and the user confirmed desktop control.

**Start with current Reims.** [Upstream now implements an interactive H.264 path](https://github.com/steelbrain/reims-vgpu/blob/85d71eb0220e3e71d7670c792057a36fe324b54c/guest/bundle/src/RgfxVideoDriver.cpp#L205-L235) for eligible x86-64 guests and NVENC hosts. If your application works there, stop. This project preserves a different approach tested on [revision 9260837](https://github.com/steelbrain/reims-vgpu/tree/926083754f2818010fbcc32137a28ef0db3d1072). It is not a patch for current master.

[**Read the illustrated field guide**](docs/Tahoe-H264-Field-Guide.pdf) · [**Agent instructions**](AGENTS.md) · [Build and recovery steps](docs/Guide.md) · [License and credits](NOTICE.md)

## Reproduce the experiment

Start from a working, disposable Reims VM. The tested configuration was Intel Tahoe 26.7.4 on Ubuntu 24.04.5, Linux 7.3, direct KVM, Ryzen 7 5800X and GeForce RTX 3060 Ti. The guest build used Xcode 26.6 Command Line Tools and the 26.5 SDK. Windows, AMD graphics, Apple silicon and other versions have not been verified with this fallback.

```sh
git clone https://github.com/jaykobdetar/reims-tahoe-h264.git
cd reims-tahoe-h264
sh tools/prepare.sh
```

Preparation checks the patch hashes and applies them to an isolated copy under `out/source`. It does not install anything. Follow the guide before building or testing a boot image. A matching Reims host and stock OpenCore configuration are prerequisites.

| Change | Purpose |
| --- | --- |
| [01 · Probe](patches/01-conference-probe.patch) | Register an encoder within a test process and exercise it with generated frames. |
| [02 · Bundle](patches/02-conference-lab.patch) | Build a separate Metal bundle that registers the provider asynchronously. |
| [03 · Default activation](patches/03-default-conference.patch) | Enable it in processes loading that experimental bundle. Set `RGFX_CONFERENCE_TRIAL=0` for a process to opt out. |

## What passed

| Installed client test | Selected encoder | Frames decoded | Median / p95 per frame |
| --- | --- | ---: | ---: |
| NV12, low latency | Reims | 90 / 90 | 3.00 / 3.97 ms |
| BGRA IOSurface, low latency | Reims | 90 / 90 | 4.65 / 7.12 ms |
| Ordinary H.264 | GVA | 90 / 90 | 4.58 / 6.16 ms |

Both opt-out controls reproduced the original failure. See the [installed results](results/installed.csv) and [standalone probe results](results/probe.csv). These are local synthetic measurements at 1280 × 800. They do not measure network or end-to-end application latency.

The provider uses private interfaces. Early requests can miss registration. It adds no HEVC support and cannot supply a missing host encoder. The repository contains source and test summaries only. It does not include a VM, macOS, account access or a prebuilt driver. Please report only sanitized versions, numeric errors and test results.

## Linux source check

After preparation, run `sh tools/check-source.sh` with GNU Make and g++. This verifies the patch checksums, shell syntax, portable H.264 parser and build plan without touching a VM.
