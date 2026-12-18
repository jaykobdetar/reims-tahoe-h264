# Source and redistribution

This is an independent research project. It carries changes for [steelbrain/reims-vgpu](https://github.com/steelbrain/reims-vgpu/tree/926083754f2818010fbcc32137a28ef0db3d1072). The patches and supporting project files use the same dual licensing as Reims, GPL-2.0-or-later OR LGPL-3.0-or-later, except for the WebKit header described below. See [LICENSE](LICENSE) and [the license texts](LICENSES/).

Patch 01 carries an adapted [WebKit CMBaseObjectSPI.h](https://github.com/WebKit/WebKit/blob/3bfbc200370710495ffa440abdd31b943c83ad7a/Source/ThirdParty/libwebrtc/Source/webrtc/webkit_sdk/WebKit/CMBaseObjectSPI.h). Its include test was adjusted. Copyright and the two-clause BSD terms are retained in the patch and reproduced here. Keep the notice with any binary distribution.

> Copyright (C) 2020 Apple Inc. All rights reserved.
>
> Redistribution and use in source and binary forms, with or without
> modification, are permitted provided that the following conditions
> are met:
> 1. Redistributions of source code must retain the above copyright
>    notice, this list of conditions and the following disclaimer.
> 2. Redistributions in binary form must reproduce the above copyright
>    notice, this list of conditions and the following disclaimer in the
>    documentation and/or other materials provided with the distribution.
>
> THIS SOFTWARE IS PROVIDED BY APPLE INC. AND ITS CONTRIBUTORS ``AS IS''
> AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO,
> THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR
> PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL APPLE INC. OR ITS CONTRIBUTORS
> BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
> CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
> SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
> INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
> CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
> ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF
> THE POSSIBILITY OF SUCH DAMAGE.

The design draws on the public [VideoToolbox conferencing request](https://developer.apple.com/documentation/videotoolbox/encoding-video-for-low-latency-conferencing), [NVEncVT ABI notes](https://github.com/mickys/nvenc/blob/90d1d6a291fac6e7bccd5689b5a04971fe46d214/docs/vt-encoder.md) and [NullMoth selection test](https://github.com/nullmoth/nvidia-macos-driver/blob/680aeb08247197aa05c7f380f4ff59189a7bc4ef/tools/test_nvencvt_lowlatency.py). Apple software, VM images, host drivers, application binaries and credentials are excluded.
