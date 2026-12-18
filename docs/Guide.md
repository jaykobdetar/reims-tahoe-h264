# Tahoe H.264 field guide

## 01 / Choose the right path

### Start with stock Reims
Try the target application on a current unmodified Reims installation. Upstream revision 85d71eb includes an interactive H.264 path for eligible Intel Tahoe guests using NVENC. If the application already works, keep that setup. We have not tested Skydive on that newer implementation.

### Identify the reference problem
The original guest could encode ordinary H.264. A VideoToolbox request with low-latency rate control failed with -12903. Skydive also logged encoder selection error -12908. A matching error alone does not prove that the same problem is present.

### Check both machines
On Ubuntu, record the kernel, CPU virtualization access, GPU and whether FFmpeg can start an NVENC session. The generated frames below use no screen input. In Tahoe, check the version with sw_vers and the architecture with uname -m.

```sh
uname -r
test -r /dev/kvm && test -w /dev/kvm && echo "KVM accessible"
nvidia-smi --query-gpu=name,driver_version --format=csv
ffmpeg -v error -f lavfi -i testsrc2=s=1280x800:r=30 -frames:v 12 -c:v h264_nvenc -f null -
```

### Decide whether to proceed
Use this fallback only with a working, disposable x86-64 Tahoe VM on the matching Reims revision. A successful host encode does not prove that the guest can use it. Stop if the guest has no working Reims Metal device, ordinary hardware encoding fails, or the build identity is unknown. This guide assumes a functioning VM and does not supply an OS installer.

## 02 / Build the tested revision

### Prepare an isolated tree
On the Intel Mac build system, use a clean directory without spaces. The reference build used Tahoe 26.7.4, Xcode 26.6 Command Line Tools, Apple Clang 21 and the macOS 26.5 SDK. Git, make, Python 3, shasum and the SDK kernel headers are required. Use the exact Reims revision listed in UPSTREAM.

```sh
git clone https://github.com/jaykobdetar/reims-tahoe-h264.git
cd reims-tahoe-h264
xcrun --sdk macosx --show-sdk-version
sdk=$(xcrun --sdk macosx --show-sdk-path)
test -d "$sdk/System/Library/Frameworks/Kernel.framework/Headers"
sh tools/prepare.sh
sh tools/build.sh
```

### Inspect the output
Preparation fetches the pinned upstream source and applies patches 01, 02 and 03 in order after verifying their hashes. To avoid a network fetch, pass the path of a trusted local Reims clone containing the pinned commit to prepare.sh. A fresh run refuses to replace out/source.

The build runs the driver, H.264, HEVC, parser and gate tests. It ad-hoc signs the research bundle, packages it in RgfxGate and builds two clients. A successful build puts these products in out/products. Nothing is installed. Stop at any build, metadata, architecture or signature failure.

```sh
(cd out/products && shasum -a 256 -c SHA256SUMS)
codesign --verify --strict out/products/reims-graphics.bundle
```

### Keep the source boundary clear
The three patches reproduce the original source changes. The surrounding scripts package the steps for reuse. Only the original build was exercised inside Tahoe. Treat a new build as unverified until the checks below pass.

## 03 / Prove the fallback first

### Run the standalone experiment
Use the matching, unmodified guest before changing boot media. Keep the repository and build outputs together. Run from the repository root in the guest. The executable looks up C++ symbols in the loaded Metal bundle. Wire version 3 alone cannot establish compatibility.

```sh
p=out/source/guest/bundle/tools/conference
sh "$p/run.sh" out/products/confcheck out/probe
```

The matrix uses 16 separate processes. Trials 1 and 16 expect the original -12903 failure. Trial 2 checks ordinary encoding. Trials 3 through 15 exercise conferencing, hardware requirements, repeated sessions, pixel formats and changing bitrate targets. Each successful case submits 90 generated frames at 1280 by 800.

### Check the returned samples
Use Python 3, FFmpeg and ffprobe with the trace_headers bitstream filter. If these tools are on Ubuntu, copy the generated out/probe directory there and use the prepared source tree. Use an empty results directory for each run.

```sh
p=out/source/guest/bundle/tools/conference
python3 "$p/verify.py" out/probe
```

### Interpret the evidence
Expect 14 successful streams, 1,260 decoded pictures and two negative controls. The checker verifies motion, keyframes, frame order and quality values. It writes verified.csv and quality.csv. Compare the counts with results/probe.csv. Timing and hashes may differ across GPUs.

If the stock controls unexpectedly succeed, recheck native support. If registration or encoding fails, stop here. The standalone provider exists only inside the test process. A successful probe does not install it in other apps.

## 04 / Prepare a reversible boot

### Protect the working VM
Obtain permission to shut down the test VM cleanly. Preserve the matching OS disk and all backing files, OpenCore disk, EFI variables, firmware and launch configuration as one recovery set. Verify the backup and create an isolated trial with its own writable OS overlay and EFI variables. Never boot two VMs against one writable disk.

### Make an offline candidate on Linux
Use a trusted, detached copy of the matching stock OpenCore image. Copy out/products from the build machine into this checkout without changing its contents. In this example the input is out/stock-copy.qcow2. Install or locate Python 3, qemu-img, sfdisk, mtools and fsck.fat. Ensure those programs are on PATH.

```sh
(cd out/products && shasum -a 256 -c SHA256SUMS)
python3 tools/candidate.py out/stock-copy.qcow2 out/products out/trial.qcow2
qemu-img check -f qcow2 out/trial.qcow2
```

The helper supports a standalone 128 MiB GPT image with one EFI partition at sector 2048, length 260063 sectors. It checks the original gate hash, the enabled kexts, the new embedded driver and the Info.plist. It changes only the RgfxGate executable in a temporary copy. It checks the EFI file inventory, FAT consistency and image conversion before creating a new file.

### Boot only the isolated trial
Record the expected installed executable hash. With the owner's approval, point the trial launcher at out/trial.qcow2 in place of its OpenCore disk. Keep its separate OS disk and EFI variables attached. Confirm the launcher actually uses that file and does not regenerate it. If the launcher cannot use a separate image, stop. Do not replace the live bundle by hand.

## 05 / Verify in Tahoe

### Test an independent client
Sign in to the trial VM. Use the same checkout and out/products on the guest. The check verifies the installed bundle signature and compares the executable with your build. The independent client loads Metal without linking the provider. It expects one registered provider during the enabled cases.

```sh
sh tools/check-guest.sh
python3 tools/verify.py out/samples
```

Run the second command on Ubuntu if needed, after transferring the synthetic samples. The decoder expects 90 moving H.264 frames in each of nv12.264, bgra.264 and ordinary.264. Use a fresh sample directory for a repeat. The full probe in step 03 performs the deeper bitstream checks.

### Read the reference measurements
The installed NV12 case selected Reims and decoded 90 of 90 frames. Median frame time was 3.00 ms and p95 was 3.97 ms. IOSurface BGRA also selected Reims and decoded 90 of 90, with 4.65 ms median and 7.12 ms p95. Ordinary H.264 stayed on GVA and decoded 90 of 90. Both opt-out controls reproduced -12903.

### Confirm the actual application
Launch the application normally after the driver is installed. Only with permission, use a disposable local page or a test document and request one harmless action. Observe whether it completed. A greeting verifies chat connectivity alone. Report application behavior separately from codec success.

The owner observed fast Skydive desktop control on the reference VM. No network latency or end-to-end timing was measured. No application files were modified.

## 06 / Diagnose and recover

### Registration is missing
The patched bundle queues registration once per process during Metal setup. A client that never loads the device or asks too early can miss it. Verify the installed hash and architecture, check the application's launch environment and reopen it normally. A zero provider count in devicecheck is a reason to stop.

### The app still fails
Confirm ordinary H.264 and both conferencing cases separately. The fallback is limited to the observed H.264 usage, explicit per-frame quality requests, even dimensions up to 1920 by 1080 and a 4 MiB access unit limit. Only 1280 by 800 was tested. It does not add HEVC or a host hardware encoder. Private interfaces may change after OS updates.

### Roll back safely
For a single test process, RGFX_CONFERENCE_TRIAL=0 disables registration in that process. This does not uninstall the bundle. For a full rollback, shut down the trial, disconnect the trial disks and resume the original untouched VM with its original configuration. Check ordinary encoding and startup again.

If you need files created in the trial, preserve its overlay and dependencies separately. Never overwrite newer user files with an old OS disk. If the guest cannot boot, leave the failed trial isolated and restore the known-good set as a unit.

### Hand back the evidence
Record versions, tests attempted, counts, selected encoders, error codes and whether the application completed the requested action. Give rollback locations privately to the owner. Do not post guest logs, screenshots, VM images, identifiers or account data. Keep upstream licensing and third-party notices with the source.
