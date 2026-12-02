# Qwen3.8-Flash-Next 80B-A3B: one model, different builds (2026-11-28)

2× RX 7900 XTX (PCIe 4.0 x8/x8), Ryzen 9 7950X3D, 60 GB RAM. Chat, prefill and TTFT are `bench.py` medians (chat: 6 answers, temp 0.6; cold prefill; TTFT on a short request). Code edit is the median of 3 runs of `scripts/opt-edit.py` (4373 output tokens). "+ …" rows add to the production Strata profile. A dash means not measured.

Avalon and Strata use different model files (IQ3KS 90 GiB vs IQ3_S 78 GiB) and different draft schemes; Avalon runs ngram-simple, which helps code edits most.

| Engine | Build / mode | GPUs / ctx | Chat t/s | Code edit t/s | Prefill 4K t/s | Prefill 32K t/s | TTFT ms | Check | Verdict |
|---|---|---|---|---|---|---|---|---|---|
| Avalon | llama.cpp fork, ROCm 10.2, IQ3KS 90 GiB, ngram+MTP | 1 / 256K | 119.3 | 281.8 | 1012 | 3768 | 288 | needle 238K 3/3 | **best** |
| Avalon | same, 2 GPUs (pipeline) | 2 / 256K | 102.7 | 310.1 | 1738 | 3127 | 231 | hangs in 10–40 % of starts | worse / unstable |
| Strata 0.1.68 | IQ3_S, 1 GPU | 1 / 128K | 85.9 | 168.0 | 1499 | 2708 | 448 | — |  |
| Strata 0.1.68 | IQ3_S, production profile (control ×9) | 2 / 256K | 74.2 | 141.4 | 1458 | 3317 | 532 | needle 236K 3/3 | production |
| Strata 0.1.68 | + EXP_MODE=8 | 2 / 256K | 75.6 | 141.1 | 1459 | 3318 | 530 | — |  |
| Strata 0.1.68 | + --spec 6 --spec-min-p 0.85 | 2 / 256K | 73.8 | 140.8 | 1462 | 3320 | 528 | — |  |
| Strata 0.1.68 | + EXP_MODE=8 + spec 6/0.85 | 2 / 256K | 73.8 | 140.2 | 1456 | 3290 | 541 | — |  |
| Strata 0.1.68 | + gfx1100 prefill flags (WMMA, PF_FUSED…) | 2 / 256K | 74.7 | — | 1455 | 3354 | 527 | — |  |
| Strata 0.1.68 | + prefill flags + EXP8 + spec 6 + prefill 24K | 2 / 256K | 71.4 | — | 1457 | 2938 | 662 | — | worse / unstable |
| Strata 0.1.68 | + --kv-resident 32768 | 2 / 256K | 72.5 | 135.7 | 1583 | 3560 | 513 | — |  |
| Strata-7900xtx | fork, ROCm 10.2, 1 GPU | 1 / 128K | 67.7 | 105.3 | 500 | 657 | 818 | — | worse / unstable |
| Strata-7900xtx | fork + author's flags, 1 GPU | 1 / 128K | 67.7 | 113.2 | 512 | 734 | 755 | — | worse / unstable |
| Strata-7900xtx | fork, 2 GPUs | 2 / 256K | 63.5 | 112.5 | 508 | 866 | 734 | — | worse / unstable |
| llama.cpp rdna r368 | -sm tensor, ncmoe 36, no MTP | 2 / 128K | 54.7 | — | 1055 | 1457 | 296 | needle 489K 3/3 (at -c 512K) |  |
| llama.cpp rdna r368 | ncmoe 36 + adaptive MTP + ngram-mod | 2 / 128K | 64.4 | — | 863 | 1248 | 532 | — |  |

**Building Avalon against the ROCm 10.2 TheRock tarball (2026-12-02):** use the tarball's `amdclang`/`amdclang++`, `CMAKE_HIP_COMPILER=<rocm>/lib/llvm/bin/clang++` and `-DCMAKE_HIP_FLAGS="-isystem <rocm>/include"`. Without `-isystem` the system ROCm headers in `/usr/include/hip` win and the build fails with `use of undeclared identifier '__ocml_exp10_f32'` in `amd_hip_bf16.h`; `--rocm-path` or a plain `-I` does not help. Script: [scripts/runners/build-avalon-therock.sh](../scripts/runners/build-avalon-therock.sh). Production since 2026-12-02: `e58be908d`, 1 GPU.
