# Earlier results: 64K window, many models (2026-11-23 … 2026-11-26)

These runs came **before** the rdna-boosts / long-context work in the main README, on different builds:
- stock HIP llama.cpp `212c547fe` (`WMMA` = default FA path, `tile` = local patch forcing the tile kernel, `FA off` with `-ub 256`);
- Vulkan llama.cpp `b12f22d2f`;
- Strata 0.2.21.1 (engine 0.1.68).

Defaults: 64K context, **f16 KV** unless a row says q8_0, `-np 1`. Single runs, not medians.

Columns:
- **Code** — decode tok/s on a 25-function Python rewrite task (with the draft model where available);
- **Prompt / Gen** — on a ~8K prompt;
- **VRAM** — after the longest prompt;
- **Tools** — tool-calling test out of 20;
- **Tests** ✅ — strict long-prompt check (53K+) and needle 3/3 passed.

Numbers here are not directly comparable with the medians in the main README.


## Winners: passed every check


*256K*

| Model / quant (file size) | Engine, build & mode | GPUs / Ctx | VRAM, GB | RAM, GB | Fits 16+32 | Code, t/s | Prompt, t/s | Gen, t/s | Tools | Tests | Junction |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Qwen3.8-Flash-Next 80B-A3B GSQ-RCO IQ3_S (84 GB) | Strata • DFlash2 (K=15, hit 98.5%) | 2x / 256K | 24.2 / 24.0 | 53.8 | ❌ | 130 | 4003 | 68 | 19/20 | ✅ | 79° |

*200K*

| Model / quant (file size) | Engine, build & mode | GPUs / Ctx | VRAM, GB | RAM, GB | Fits 16+32 | Code, t/s | Prompt, t/s | Gen, t/s | Tools | Tests | Junction |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Qwen3.6-35B-A3B UD-IQ3_XXS (13.6 GB) | llama.cpp • Vulkan, FA on + MTP3 (q8_0 KV) | 1x / 200K | 17.3 | <1 | ❌ | 282 | 692 | 93 | 20/20 | ✅ | 92° |
| Qwen3.6-35B-A3B UD-IQ4_XS (17.5 GB) | llama.cpp • Vulkan, FA on + MTP3 (f16 KV) | 1x / 200K | 23.5 | <1 | ❌ | 271 | 690 | 112 | 20/20 | ✅ | 94° |
|  | llama.cpp • Vulkan, FA on + MTP3 (q8_0 KV) | 1x / 200K | 21.5 | <1 | ❌ | 267 | 688 | 90 | 20/20 | ✅ | 93° |
|  | llama.cpp • Vulkan, FA on + MTP2 • moe-cache 7 GB (q8 KV) | 1x / 200K | 14.5 | 18.0 | ✅ | 92 | 650 | 60 | 18/20 | ✅ | 84° |

*128K*

| Model / quant (file size) | Engine, build & mode | GPUs / Ctx | VRAM, GB | RAM, GB | Fits 16+32 | Code, t/s | Prompt, t/s | Gen, t/s | Tools | Tests | Junction |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Qwen3.6-35B-A3B UD-IQ4_XS (17.5 GB) | llama.cpp • Vulkan, FA on + MTP3 (f16 KV) | 1x / 128K | 21.6 | <1 | ❌ | 270 | 690 | 148 | 20/20 | ✅ | 91° |
| Qwen3.8-Flash-Next Gyro-S 80B-A3B TQ1_0 (55 GB) | Strata • MTP (hit 100.0%) | 2x / 128K | 24.1 / 11.4 | 33.1 | ❌ | 138 | 4001 | 67 | 19/20 | ✅ | 79° |
| Qwen3.8-Flash-Next 80B-A3B GSQ-RCO IQ3_S (84 GB) | Strata • DFlash2 (K=15, hit 99.4%) | 2x / 128K | 24.1 / 24.0 | 54.0 | ❌ | 126 | 4434 | 65 | 20/20 | ✅ | 73° |
|  | Strata • DFlash2 (K=15, hit 95.0%) | 1x / 128K | 23.9 | 55.1 | ❌ | 120 | 3250 | 80 | 20/20 | ✅ | 87° |
| Swift 1.5 80B-A3B GSQ-RCO IQ3_S (84 GB) | Strata • MTP (hit 97.8%) | 2x / 128K | 24.1 / 24.0 | 53.9 | ❌ | 103 | 3471 | 95 | 20/20 | ✅ | 70° |
| Qwen3.8-Flash-Next 80B-A3B GSQ-RCO Q2_0 (66 GB) | Strata • MTP (hit 99.9%) | 2x / 128K | 23.9 / 20.1 | 46.5 | ❌ | 103 | 5153 | 50 | 19/20 | ✅ | 70° |
| Qwen3.6-35B-A3B UD-Q4_K_XL (21.0 GB) | Strata • 148/256 experts in VRAM + RAM | 1x / 128K | 24.0 | 19.6 | ❌ | 92 | 575 | 99 | 18/20 | ✅ | 80° |
| Tencent Hy4-Flash 220B-A12B SQ-64 (130 GB) | Strata • DFly2 (K=7, 15+27 layers + SSD stream) | 2x / 128K | 24.3 / 23.2 | 17.7 | ❌ | 87 | 877 | 48 | 20/20 | ✅ | 87° |
| Inkling-2-Mini 26.4B-A3.4B UD-Q4_K_XL (19.0 GB) | Strata • DSpark Block-8 (EP2 p2p, all experts in VRAM) | 2x / 128K | 20.6 / 8.0 | 4.5 | ❌ | 65 | 2704 | 72 | 18/20 | ✅ | 92° |

*64K*

| Model / quant (file size) | Engine, build & mode | GPUs / Ctx | VRAM, GB | RAM, GB | Fits 16+32 | Code, t/s | Prompt, t/s | Gen, t/s | Tools | Tests | Junction |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Qwen3.6-35B-A3B UD-IQ3_XXS (13.6 GB) | llama.cpp • Vulkan, FA on + MTP3 | 1x / 64K | 15.4 | <1 | ✅ | 279 | 2825 | 223 | 20/20 | ✅ | 90° |
| Qwen3.6-35B-A3B UD-IQ4_XS (17.5 GB) | llama.cpp • Vulkan, FA on + MTP3 (all in VRAM) | 1x / 64K | 19.8 | <1 | ❌ | 267 | 2922 | 213 | 20/20 | ✅ | 90° |
| Qwen3.6-35B-A3B Q8_0 (35.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 2x / 64K | 19.2 / 19.8 | <1 | ❌ | 178 | 4065 | 148 | 20/20 | ✅ | 88° |
| Gemma 4 12B Q8_0 (12.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 1x / 64K | 14.4 | <1 | ✅ | 161 | 1634 | 129 | 18/20 | ✅ | 88° |
| Qwen3.8-Flash-Next Gyro-S 80B-A3B TQ1_0 (55 GB) | Strata • MTP (hit 99.4%) | 1x / 64K | 23.9 | 31.3 | ❌ | 148 | 3127 | 87 | 19/20 | ✅ | 86° |
| Qwen3.6-35B-A3B UD-IQ3_XXS (13.6 GB) | Strata • all experts in VRAM (no MTP) | 1x / 64K | 20.0 | 0.9 | ❌ | 143 | 1385 | 151 | 20/20 | ✅ | 85° |
| Ornith-1.5-35B-A3B Q4_K_M (20.5 GB) | llama.cpp • Vulkan, FA on (all in VRAM) | 1x / 64K | 21.6 | <1 | ❌ | 140 | 3284 | 136 | 19/20 | ✅ | 88° |
| GLM-4.7-Flash 30B UD-Q3_K_XL (13.0 GB) | llama.cpp • Vulkan, FA on (all in VRAM) | 1x / 64K | 16.7 | <1 | ❌ | 134 | 2655 | 116 | 20/20 | ✅ | 91° |
| Qwen3.6-35B-A3B UD-Q4_K_XL (21.0 GB) | llama.cpp • Vulkan, FA on (all in VRAM) | 1x / 64K | 22.5 | <1 | ❌ | 131 | 3382 | 127 | 19/20 | ✅ | 88° |
| Qwen3.6-35B-A3B UD-IQ4_XS (17.5 GB) | llama.cpp • Vulkan, FA on + MTP3 • moe-cache 8 GB (in RAM) | 1x / 64K | 14.0 | 18.0 | ✅ | 130 | 841 | 81 | 18/20 | ✅ | 74° |
|  | Strata • 228/256 experts in VRAM + RAM | 1x / 64K | 24.0 | 15.6 | ❌ | 121 | 1194 | 130 | 20/20 | ✅ | 79° |
| Qwen3.8-27B UD-IQ4_XS (14.8 GB) | llama.cpp • Vulkan, FA on + MTP3 | 1x / 64K | 18.6 | <1 | ❌ | 118 | 858 | 82 | 19/20 | ✅ | 82° |
| Qwen3.8-27B UD-IQ3_XXS (11.8 GB) | llama.cpp • Vulkan, FA on + MTP3 | 1x / 64K | 14.1 | <1 | ✅ | 114 | 805 | 78 | 19/20 | ✅ | 84° |
| Qwen3.6-35B-A3B UD-Q3_K_XL (15.8 GB) | llama.cpp • ROCm 212c, FA off | 1x / 64K | 20.0 | <1 | ❌ | 103 | 2540 | 90 | 18/20 | ✅ | 88° |
| Qwen3.8-27B UD-Q4_K_M (16.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 2x / 64K | 9.8 / 12.2 | <1 | ❌ | 84 | 1163 | 54 | 20/20 | ✅ | 82° |
| Qwen3.5-9B Q8_0 (9.5 GB) | llama.cpp • Vulkan, FA on | 1x / 64K | 10.6 | <1 | ✅ | 77 | 3012 | 73 | 19/20 | ✅ | 83° |
| GLM-4.7-Flash 30B UD-Q3_K_XL (13.0 GB) | llama.cpp • Vulkan, FA on • n-cpu-moe 10 (10 layers in RAM) | 1x / 64K | 14.5 | 3.5 | ✅ | 77 | 910 | 72 | 18/20 | ✅ | 89° |
| Qwen3.8-Flash-Next 80B-A3B GSQ-RCO IQ3_S (84 GB) | llama.cpp • ROCm 212c, FA off -ub 256 + MTP3 (RPC) | 4x / 64K | 24.4/18.4 + RPC | 29.0 | ❌ | 68 | 1069 | 44 | 20/20 | ✅ | 91° |
| Qwen3.8-Flash-Next 80B-A3B Unsloth UD-Q4_K_XL (111 GB) | llama.cpp • ROCm 212c, FA on + MTP3 (RPC) | 4x / 64K | 21.3/22.2/23.0/21.8 | 4.0 | ❌ | 66 | 1075 | 43 | 20/20 | ✅ | 92° |
| Qwen3.6-35B-A3B UD-Q4_K_XL (21.0 GB) | llama.cpp • Vulkan, FA on + MTP3 • moe-cache 8 GB (in RAM) | 1x / 64K | 14.2 | 22.0 | ✅ | 64 | 608 | 51 | 18/20 | ✅ | 75° |
| Ornith-1.5-35B-A3B Q4_K_M (20.5 GB) | llama.cpp • Vulkan, FA on • moe-cache 8 GB (in RAM) | 1x / 64K | 11.6 | 21.0 | ✅ | 42 | 656 | 37 | 20/20 | ✅ | 75° |

## All models

**All local LLM tests: llama.cpp (Vulkan / ROCm) and Strata on RX 7900 XTX — 2026-11-25**

*1. Single GPU: up to 16 GB VRAM + 32 GB RAM and 24 GB VRAM (context 64K–200K)*

| Model / quant (file) | Engine, build & mode | Context | VRAM, GB | RAM, GB | Fits 16+32 | Code, t/s | Prompt, t/s | Gen, t/s | Tools | Tests | Junction |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Qwen3.6-35B-A3B UD-IQ3_XXS (13.6 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 15.6 | <1 | ✅ | 279 | 2825 | 223 | 20/20 | ✅ | 91° |
|  | llama.cpp • Vulkan, FA on | 64K | 13.9 | <1 | ✅ | 144 | 3005 | 139 | 20/20 | ✅ | 88° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 14.2 | <1 | ✅ | 114 | 2849 | 111 | 20/20 | ✅ | 92° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 14.3 | <1 | ✅ | 114 | 2849 | 111 | 20/20 | ❌ | 92° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 22.4 | <1 | ❌ | 108 | 2399 | 94 | 20/20 | ✅ | 92° |
|  | Strata • all experts in VRAM (no MTP) | 64K | 20.0 | 0.9 | ❌ | 143 | 1385 | 151 | 20/20 | ✅ | 85° |
|  | llama.cpp • Vulkan, FA on + MTP3 (q8_0 KV) | 200K | 17.3 | <1 | ❌ | 282 | 692 | 93 | 20/20 | ✅ | 92° |
| Qwen3.6-35B-A3B UD-IQ4_XS (17.5 GB) | llama.cpp • Vulkan, FA on + MTP3 • moe-cache 8 GB (in RAM) | 64K | 14.0 | 18.0 | ✅ | 130 | 841 | 81 | 18/20 | ✅ | 74° |
|  | llama.cpp • Vulkan, FA on + MTP2 • moe-cache 7 GB (q8 KV) | 200K | 14.5 | 18.0 | ✅ | 92 | 650 | 60 | 18/20 | ✅ | 84° |
|  | llama.cpp • Vulkan, FA on + MTP3 (fully in VRAM) | 64K | 19.8 | <1 | ❌ | 267 | 2922 | 213 | 20/20 | ✅ | 90° |
|  | Strata • 228/256 experts in VRAM + RAM | 64K | 24.0 | 15.6 | ❌ | 121 | 1194 | 130 | 20/20 | ✅ | 79° |
|  | llama.cpp • Vulkan, FA on + MTP3 (f16 KV) | 128K | 21.6 | <1 | ❌ | 270 | 690 | 148 | 20/20 | ✅ | 91° |
|  | llama.cpp • Vulkan, FA on + MTP3 (f16 KV, fully in VRAM) | 200K | 23.5 | <1 | ❌ | 271 | 690 | 112 | 20/20 | ✅ | 94° |
|  | llama.cpp • Vulkan, FA on + MTP3 (q8_0 KV) | 200K | 21.5 | <1 | ❌ | 267 | 688 | 90 | 20/20 | ✅ | 93° |
|  | llama.cpp • ROCm 212c, FA off | 64K | 23.3 | <1 | ❌ | 103 | 2500 | 90 | 19/20 | ✅ | 89° |
| Qwen3.6-35B-A3B UD-Q3_K_XL (15.8 GB) | llama.cpp • ROCm 212c, FA off | 64K | 20.0 | <1 | ❌ | 103 | 2540 | 90 | 18/20 | ✅ | 88° |
| Qwen3.6-35B-A3B UD-Q4_K_XL (21.0 GB) | llama.cpp • Vulkan, FA on + MTP3 • moe-cache 8 GB (in RAM) | 64K | 14.2 | 22.0 | ✅ | 64 | 608 | 51 | 18/20 | ✅ | 75° |
|  | llama.cpp • Vulkan, FA on (fully in VRAM) | 64K | 22.5 | <1 | ❌ | 131 | 3382 | 127 | 19/20 | ✅ | 88° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 22.8 | <1 | ❌ | 106 | 3220 | 103 | 19/20 | ✅ | 89° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 22.9 | <1 | ❌ | 105 | 3093 | 103 | 19/20 | ❌ | 89° |
|  | Strata • 153/256 experts in VRAM + RAM | 64K | 24.1 | 19.9 | ❌ | 100 | 679 | 101 | 20/20 | ✅ | 85° |
|  | Strata • 148/256 experts in VRAM + RAM | 128K | 24.0 | 19.6 | ❌ | 92 | 575 | 99 | 18/20 | ✅ | 80° |
| Gemma 4 26B-A4B UD-IQ4_XS (13.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 15.6 | <1 | ✅ | 257 | 2777 | 195 | 15/20 | ✅ | 90° |
|  | llama.cpp • Vulkan, FA on | 64K | 15.1 | <1 | ✅ | 127 | 2784 | 123 | 15/20 | ✅ | 97° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 15.3 | <1 | ✅ | 91 | 2488 | 89 | 15/20 | ✅ | 102° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 15.4 | <1 | ✅ | 91 | 2488 | 89 | 15/20 | ✅ | 107° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 24.3 | <1 | ❌ | 82 | 1257 | 74 | 15/20 | ✅ | 94° |
| Gemma 4 26B-A4B UD-Q4_K_XL (17.0 GB) | llama.cpp • Vulkan, FA on + MTP3 • n-cpu-moe 10 (in RAM) | 64K | 14.7 | 6.0 | ✅ | 112 | 1059 | 94 | 17/20 | ✅ | 69° |
|  | llama.cpp • Vulkan, FA on + MTP3 (fully in VRAM) | 64K | 18.9 | <1 | ❌ | 261 | 2909 | 214 | 15/20 | ✅ | 91° |
|  | llama.cpp • Vulkan, FA on (fully in VRAM) | 64K | 18.3 | <1 | ❌ | 125 | 3073 | 121 | 16/20 | ✅ | 88° |
| GLM-4.7-Flash 30B UD-Q3_K_XL (13.0 GB) | llama.cpp • Vulkan, FA on • n-cpu-moe 10 (10 layers in RAM) | 64K | 14.5 | 3.5 | ✅ | 77 | 910 | 72 | 18/20 | ✅ | 89° |
|  | llama.cpp • Vulkan, FA on | 64K | 16.7 | <1 | ❌ | 134 | 1461 | 116 | 20/20 | ✅ | 99° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 17.0 | <1 | ❌ | 89 | 1265 | 82 | 20/20 | ✅ | 97° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 17.0 | <1 | ❌ | 89 | 1265 | 82 | 20/20 | ✅ | 105° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 19.9 | <1 | ❌ | 60 | 1435 | 32 | 20/20 | ✅ | 108° |
| Ornith-1.5-35B-A3B Q4_K_M (20.5 GB) | llama.cpp • Vulkan, FA on • moe-cache 8 GB (in RAM) | 64K | 11.6 | 21.0 | ✅ | 42 | 656 | 37 | 20/20 | ✅ | 75° |
|  | llama.cpp • Vulkan, FA on (fully in VRAM) | 64K | 21.6 | <1 | ❌ | 140 | 3284 | 136 | 19/20 | ✅ | 88° |
| LFM2.5-24B-A2B Q4_K_M (13.8 GB) | llama.cpp • Vulkan, FA on | 64K | 15.5 | <1 | ✅ | 223 | 4950 | 212 | 17/20 | ✅ | 89° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 15.8 | <1 | ❌ | 171 | 3639 | 166 | 17/20 | ✅ | 92° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 15.9 | <1 | ❌ | 171 | 3639 | 166 | 17/20 | ❌ | 92° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 21.1 | <1 | ❌ | 165 | 3978 | 139 | 17/20 | ❌ | 94° |
| Qwen3.8-27B UD-IQ3_XXS (11.8 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 15.5 | <1 | ✅ | 114 | 805 | 78 | 19/20 | ✅ | 67° |
|  | llama.cpp • Vulkan, FA on | 64K | 14.4 | <1 | ✅ | 50 | 839 | 49 | 19/20 | ✅ | 67° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 14.8 | <1 | ✅ | 43 | 620 | 42 | 19/20 | ✅ | 71° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 15.1 | <1 | ✅ | 43 | 620 | 42 | 19/20 | ❌ | 88° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 16.8 | <1 | ❌ | 40 | 545 | 35 | 19/20 | ✅ | 101° |
| Qwen3.8-27B UD-IQ4_XS (14.8 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 18.6 | <1 | ❌ | 118 | 858 | 82 | 19/20 | ✅ | 82° |
|  | llama.cpp • ROCm 212c, FA off + MTP3 | 64K | 24.4 | <1 | ❌ | 100 | 735 | 27 | 19/20 | ✅ | 89° |
| Gemma 4 12B Q8_0 (12.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 14.5 | <1 | ✅ | 161 | 1634 | 129 | 18/20 | ✅ | 86° |
|  | llama.cpp • Vulkan, FA on | 64K | 13.9 | <1 | ✅ | 52 | 1658 | 52 | 18/20 | ✅ | 101° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 14.3 | <1 | ✅ | 48 | 1029 | 48 | 18/20 | ✅ | 102° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 14.4 | <1 | ✅ | 48 | 1029 | 48 | 18/20 | ✅ | 91° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 24.2 | <1 | ❌ | 45 | 604 | 41 | 18/20 | ✅ | 97° |
| Ornith-1.5-9B Q8_0 (9.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 11.5 | <1 | ✅ | 176 | 2825 | 143 | 18/20 | ✅ | 87° |
|  | llama.cpp • Vulkan, FA on | 64K | 10.6 | <1 | ✅ | 78 | 3075 | 76 | 18/20 | ✅ | 77° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 10.7 | <1 | ✅ | 76 | 1791 | 74 | 18/20 | ❌ | 91° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 10.8 | <1 | ✅ | 76 | 1791 | 74 | 18/20 | ❌ | 84° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 19.2 | <1 | ❌ | 72 | 1802 | 66 | 18/20 | ✅ | 90° |
| Qwen3.5-9B Q8_0 (9.5 GB) | llama.cpp • Vulkan, FA on | 64K | 10.6 | <1 | ✅ | 77 | 3012 | 73 | 19/20 | ✅ | 98° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 10.7 | <1 | ✅ | 72 | 1682 | 69 | 19/20 | ❌ | 96° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 10.8 | <1 | ✅ | 72 | 1682 | 69 | 19/20 | ❌ | 97° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 19.2 | <1 | ❌ | 73 | 1766 | 62 | 19/20 | ✅ | 104° |
| Nemotron-3.5-Bolt-E4B UD-Q6_K_XL (5.2 GB) | llama.cpp • Vulkan, FA on | 64K | 6.3 | <1 | ✅ | 110 | 6499 | 107 | 17/20 | ✅ | 89° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 6.5 | <1 | ✅ | 91 | 4240 | 88 | 17/20 | ✅ | 97° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 6.5 | <1 | ✅ | 91 | 4240 | 88 | 17/20 | ✅ | 96° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 10.4 | <1 | ✅ | 85 | 2939 | 78 | 17/20 | ✅ | 70° |
| Mistral-Small-3.1-24B Q4_K_M (14.3 GB) | llama.cpp • Vulkan, FA on • -ngl 28, q8_0 KV (12 layers in RAM) | 64K | 13.5 | 5.5 | ✅ | 11 | 430 | 9 | 0/20 | ✅ | 70° |
|  | llama.cpp • Vulkan, FA on • -ngl 999, q8_0 KV (fully in VRAM) | 64K | 19.4 | <1 | ❌ | 50 | 996 | 47 | 0/20 | ❌ | 82° |
| QwQ-32B Q4_K_M (19.9 GB) | llama.cpp • Vulkan, FA on • -ngl 38, q8_0 KV (26 layers in RAM) | 64K | 16.5 | 11.0 | ❌ | 6.1 | 30 | 4.9 | 12/20 | ✅ | 63° |
|  | llama.cpp • Vulkan, FA on • -ngl 999, q8_0 KV (fully in VRAM) | 64K | 24.5 | 3.4 | ❌ | 25 | 130 | 14 | 12/20 | ✅ | 81° |
| DeepSeek-R1-Distill-Qwen-32B Q4_K_M (19.9 GB) | llama.cpp • Vulkan, FA on • -ngl 36, q8_0 KV (28 layers in RAM) | 64K | 15.7 | 4.2 | ✅ | 5.8 | 58 | 4.6 | 0/20 | ✅ | 64° |
|  | llama.cpp • Vulkan, FA on • -ngl 999, q8_0 KV (fully in VRAM) | 64K | 24.5 | 3.5 | ❌ | 25 | 105 | 14 | 0/20 | ✅ | 75° |

*2. 24B–35B models on 1–2 GPUs: MoE vs dense 24B/32B and engines (context 64K–128K)*

| Model / quant (file) | Engine, build & mode | GPUs / Ctx | VRAM, GB | RAM, GB | Fits 16+32 | Code, t/s | Prompt, t/s | Gen, t/s | Tools | Tests | Junction |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Qwen3.6-35B-A3B Q8_0 (35.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 2x / 64K | 19.2 / 19.8 | <1 | ❌ | 178 | 4065 | 148 | 20/20 | ✅ | 88° |
|  | llama.cpp • Vulkan, FA on (no MTP) | 2x / 64K | 19.2 / 18.1 | <1 | ❌ | 90 | 5160 | 86 | 19/20 | ✅ | 86° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 2x / 64K | 21.9 / 23.1 | <1 | ❌ | 75 | 2986 | 36 | 20/20 | ✅ | 91° |
|  | Strata • no built-in MTP | 2x / 128K | 24.1 / 23.3 | 33.6 | ❌ | 68 | 820 | 74 | 20/20 | ✅ | 85° |
| Inkling-2-Mini 26.4B-A3.4B UD-Q4_K_XL (19.0 GB) | Strata • DSpark Block-8 (EP2 p2p, all experts in VRAM) | 2x / 128K | 20.6 / 8.0 | 4.5 | ❌ | 65 | 2704 | 72 | 18/20 | ✅ | 92° |
|  | Strata • DSpark Block-8, FP8 KV | 1x / 64K | 20.7 | 4.3 | ❌ | 66 | 1943 | 75 | 16/20 | ✅ | 89° |
|  | Strata • DSpark Block-8 (cache 14.6 GB) | 1x / 128K | 23.6 | 3.7 | ❌ | 67 | 1876 | 75 | 16/20 | ✅ | 87° |
|  | llama.cpp • ROCm 212c, FA on (no DSpark) | 2x / 64K | 24.3 / 2.1 | <1 | ❌ | 16 | 554 | 15 | 17/20 | ✅ | 78° |
| Qwen3.8-27B UD-Q4_K_M (16.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 2x / 64K | 9.8 / 12.2 | <1 | ❌ | 84 | 1163 | 54 | 20/20 | ✅ | 82° |
|  | llama.cpp • ROCm 212c, FA off + MTP3 | 2x / 64K | 22.3 / 21.9 | <1 | ❌ | 80 | 735 | 27 | 19/20 | ✅ | 88° |
| Qwen3.8-27B Q8_0 (28.5 GB) | llama.cpp • ROCm 212c, FA on | 2x / 64K | 15.9 / 16.4 | <1 | ❌ | 24 | 905 | 24 | 18/20 | ❌ | 85° |
| Mistral-Small-3.1-24B Q8_0 (25.0 GB) | llama.cpp • Vulkan, FA on | 2x / 64K | 18.1 / 17.3 | <1 | ❌ | 28 | 1779 | 27 | 0/20 | ✅ | 77° |
| QwQ-32B Q8_0 (34.8 GB) | llama.cpp • Vulkan, FA on | 2x / 64K | 24.5 / 24.3 | <1 | ❌ | 19 | 90 | 17 | 14/20 | ✅ | 72° |
| DeepSeek-R1-Distill-Qwen-32B Q8_0 (34.8 GB) | llama.cpp • Vulkan, FA on | 2x / 64K | 24.5 / 24.3 | <1 | ❌ | 19 | 91 | 17 | 0/20 | ✅ | 63° |
| Qwen3-32B-abliterated Q5_K_M (23.2 GB) | llama.cpp • ROCm tile (NO_WMMA), FA on | 2x / 64K | 17.3 / 16.9 | <1 | ❌ | 28 | 982 | 26 | 16/20 | ✅ | 86° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 2x / 64K | 20.8 / 20.2 | <1 | ❌ | 28 | 982 | 26 | 16/20 | ❌ | 86° |
| Qwen2.5-Coder-32B Q4_K_M (19.9 GB) | llama.cpp • ROCm 212c, FA on | 2x / 64K | 19.1 / 18.6 | <1 | ❌ | 31 | 1058 | 27 | 0/20 | ❌ | 85° |

*3. 70B–220B models: Strata on 1–2 GPUs vs llama.cpp RPC on 4 GPUs (context 64K–256K)*

| Model / quant (file) | Engine, build & mode | GPUs / Ctx | VRAM, GB | RAM, GB | Fits 16+32 | Code, t/s | Prompt, t/s | Gen, t/s | Tools | Tests | Junction |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Qwen3.8-Flash-Next 80B-A3B GSQ-RCO IQ3_S (84 GB) | Strata • DFlash2 (K=15, hit 99.4%) | 2x / 128K | 24.1 / 24.0 | 54.0 | ❌ | 126 | 4434 | 65 | 20/20 | ✅ | 73° |
|  | Strata • DFlash2 (K=15, hit 98.5%) | 2x / 256K | 24.2 / 24.0 | 53.8 | ❌ | 130 | 4003 | 68 | 19/20 | ✅ | 79° |
|  | Strata • DFlash2 (K=15, hit 95.0%) | 1x / 128K | 23.9 | 55.1 | ❌ | 120 | 3250 | 80 | 20/20 | ✅ | 87° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 + MTP3 (RPC) | 4x / 64K | 24.4/18.4 + RPC | 29.0 | ❌ | 68 | 1069 | 44 | 20/20 | ✅ | 91° |
|  | llama.cpp • ROCm 212c, FA on + MTP3 (RPC) | 4x / 64K | 20.1/16.0 + RPC | 29.0 | ❌ | 18 | 1353 | 17 | 20/20 | ❌ | 89° |
| Qwen3.8-Flash-Next 80B-A3B GSQ-RCO Q2_0 (66 GB) | Strata • MTP (hit 99.9%) | 2x / 128K | 23.9 / 20.1 | 46.5 | ❌ | 103 | 5153 | 50 | 19/20 | ✅ | 70° |
| Qwen3.8-Flash-Next Gyro-S 80B-A3B TQ1_0 (55 GB) | Strata • MTP (hit 99.4%) | 1x / 64K | 23.9 | 31.3 | ❌ | 148 | 3127 | 87 | 19/20 | ✅ | 86° |
|  | Strata • MTP (hit 100.0%) | 2x / 128K | 24.1 / 11.4 | 33.1 | ❌ | 138 | 4001 | 67 | 19/20 | ✅ | 79° |
| Qwen3.8-Flash-Next Coder 80B GSQ-RCO IQ1_M (58 GB) | Strata • MTP (hit 91.9%, needle 1/3) | 1x / 128K | 24.2 | 36.1 | ❌ | 143 | 3418 | 93 | 20/20 | ❌ | 89° |
|  | Strata • MTP (hit 99.3%, needle 1/3) | 2x / 128K | 24.1 / 10.9 | 37.5 | ❌ | 110 | 3785 | 84 | 20/20 | ❌ | 81° |
| Swift 1.5 80B-A3B GSQ-RCO IQ3_S (84 GB) | Strata • MTP (hit 97.8%) | 2x / 128K | 24.1 / 24.0 | 53.9 | ❌ | 103 | 3471 | 95 | 20/20 | ✅ | 70° |
| Tencent Hy4-Flash 220B-A12B SQ-64 (130 GB) | Strata • DFly2 (K=7, 15+27 layers + SSD streaming) | 2x / 128K | 24.3 / 23.2 | 17.7 | ❌ | 87 | 877 | 48 | 20/20 | ✅ | 87° |
| Qwen3.8-Flash-Next 80B-A3B Unsloth UD-Q4_K_XL (111 GB) | llama.cpp • ROCm 212c, FA on + MTP3 (RPC) | 4x / 64K | 21.3/22.2/23.0/21.8 | 4.0 | ❌ | 66 | 1075 | 43 | 20/20 | ✅ | 92° |
|  | Strata • DFlash2 (SSD spill, hit 73.6%) | 2x / 128K | 0.1 / 24.1 | 56.6 | ❌ | 24 | 1247 | 25 | 20/20 | ❌ | 71° |
| Hermes-4-70B IQ4_XS (38.0 GB) | llama.cpp • ROCm 212c (RPC) | 4x / 64K | 16.4/15.9/15.7/15.1 | <1 | ❌ | 17 | 371 | 17 | 18/20 | ❌ | 89° |
| Llama-3.3-70B Q5_K_M (49.0 GB) | llama.cpp • ROCm 212c, FA on (RPC) | 4x / 64K | 18.9/18.6/19.1/18.5 | <1 | ❌ | 14 | 536 | 13 | 17/20 | ✅ | 90° |

- One summary of all tested models, llama.cpp builds (Vulkan, ROCm tile NO_WMMA, ROCm WMMA, ROCm FA off) and Strata 0.2.21.1 (build 0.1.68) on RX 7900 XTX (24 GB).
- RPC mode (4x): two identical hosts (each Ryzen 9 7950X3D, 2x RX 7900 XTX 24 GB, 64 GB DDR5; 96 GB VRAM + 128 GB DDR5 total) over a direct USB4 cable (thunderbolt-net, ~14 Gbit/s).
- "Fits 16+32" = peak VRAM ≤ 15.8 GB and system RAM ≤ 24 GB. "Tests" = strict long-prompt check (53K–236K) and needle passed without errors or garbage.
- For ROCm 212c (WMMA) the answer integrity at 53K was checked (ROCm FA kernel speed is the same as the tile build). OOM marks configs that overflow 24 GB with FA off.
- Main findings: 1) Vulkan is ~25% faster than ROCm and does not hit the WMMA FA bug (#30884); 2) 26B–35B MoE with an expert cache in 16 GB VRAM + 32 GB RAM give 64–130 tok/s, dense 24B–32B drop to 6–11 tok/s;
- 3) Strata on a single host (1–2x 24 GB VRAM + 64 GB RAM) runs 80B Flash-Next / Gyro-S / Swift 1.5 at 103–148 tok/s (twice as fast as 4 GPUs over llama.cpp RPC) and the 220B Tencent Hy4-Flash at 87 tok/s.

## Models that fit 16 GB VRAM

**Models that fit in 16 GB VRAM (64K context): 5 modes on a single GPU — 2026-11-25**

| Model / quant (file size) | Engine, build & mode | Context | VRAM, GB | Fits 16 GB | Code, t/s | Prompt, t/s | Gen, t/s | Tools | Tests | Junction |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen3.6-35B-A3B UD-IQ3_XXS (13.6 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 15.6 | ✅ | 279 | 2825 | 223 | 20/20 | ✅ | 91° |
|  | llama.cpp • Vulkan, FA on | 64K | 13.9 | ✅ | 144 | 3005 | 139 | 20/20 | ✅ | 88° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 14.2 | ✅ | 114 | 2849 | 111 | 20/20 | ✅ | 92° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 14.3 | ✅ | 114 | 2849 | 111 | 20/20 | ❌ | 92° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 22.4 | ❌ | 108 | 2399 | 94 | 20/20 | ✅ | 92° |
| Gemma 4 26B-A4B UD-IQ4_XS (13.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 15.6 | ✅ | 257 | 2777 | 195 | 15/20 | ✅ | 90° |
|  | llama.cpp • Vulkan, FA on | 64K | 15.1 | ✅ | 127 | 2784 | 123 | 15/20 | ✅ | 97° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 15.3 | ✅ | 91 | 2488 | 89 | 15/20 | ✅ | 102° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 15.4 | ✅ | 91 | 2488 | 89 | 15/20 | ✅ | 107° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 24.3 | ❌ | 82 | 1257 | 74 | 15/20 | ✅ | 94° |
| LFM2.5-24B-A2B Q4_K_M (13.8 GB) | llama.cpp • Vulkan, FA on | 64K | 15.5 | ✅ | 223 | 4950 | 212 | 17/20 | ✅ | 89° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 15.8 | ❌ | 171 | 3639 | 166 | 17/20 | ✅ | 92° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 15.9 | ❌ | 171 | 3639 | 166 | 17/20 | ❌ | 92° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 21.1 | ❌ | 165 | 3978 | 139 | 17/20 | ❌ | 94° |
| GLM-4.7-Flash 30B UD-Q3_K_XL (13.0 GB) | llama.cpp • Vulkan, FA on | 64K | 16.7 | ❌ | 134 | 1461 | 116 | 20/20 | ✅ | 99° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 17.0 | ❌ | 89 | 1265 | 82 | 20/20 | ✅ | 97° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 17.0 | ❌ | 89 | 1265 | 82 | 20/20 | ✅ | 105° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 19.9 | ❌ | 60 | 1435 | 32 | 20/20 | ✅ | 108° |
| Qwen3.8-27B UD-IQ3_XXS (11.8 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 15.5 | ✅ | 114 | 805 | 78 | 19/20 | ✅ | 67° |
|  | llama.cpp • Vulkan, FA on | 64K | 14.4 | ✅ | 50 | 839 | 49 | 19/20 | ✅ | 67° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 14.8 | ✅ | 43 | 620 | 42 | 19/20 | ✅ | 71° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 15.1 | ✅ | 43 | 620 | 42 | 19/20 | ❌ | 88° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 16.8 | ❌ | 40 | 545 | 35 | 19/20 | ✅ | 101° |
| Gemma 4 12B Q8_0 (12.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 14.5 | ✅ | 161 | 1634 | 129 | 18/20 | ✅ | 86° |
|  | llama.cpp • Vulkan, FA on | 64K | 13.9 | ✅ | 52 | 1658 | 52 | 18/20 | ✅ | 101° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 14.3 | ✅ | 48 | 1029 | 48 | 18/20 | ✅ | 102° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 14.4 | ✅ | 48 | 1029 | 48 | 18/20 | ✅ | 91° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 24.2 | ❌ | 45 | 604 | 41 | 18/20 | ✅ | 97° |
| Ornith-1.5-9B Q8_0 (9.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 11.5 | ✅ | 176 | 2825 | 143 | 18/20 | ✅ | 87° |
|  | llama.cpp • Vulkan, FA on | 64K | 10.6 | ✅ | 78 | 3075 | 76 | 18/20 | ✅ | 77° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 10.7 | ✅ | 76 | 1791 | 74 | 18/20 | ❌ | 91° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 10.8 | ✅ | 76 | 1791 | 74 | 18/20 | ❌ | 84° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 19.2 | ❌ | 72 | 1802 | 66 | 18/20 | ✅ | 90° |
| Qwen3.5-9B Q8_0 (9.5 GB) | llama.cpp • Vulkan, FA on | 64K | 10.6 | ✅ | 77 | 3012 | 73 | 19/20 | ✅ | 98° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 10.7 | ✅ | 72 | 1682 | 69 | 19/20 | ❌ | 96° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 10.8 | ✅ | 72 | 1682 | 69 | 19/20 | ❌ | 97° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 19.2 | ❌ | 73 | 1766 | 62 | 19/20 | ✅ | 104° |
| Nemotron-3.5-Bolt-E4B UD-Q6_K_XL (5.2 GB) | llama.cpp • Vulkan, FA on | 64K | 6.3 | ✅ | 110 | 6499 | 107 | 17/20 | ✅ | 89° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 6.5 | ✅ | 91 | 4240 | 88 | 17/20 | ✅ | 97° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 6.5 | ✅ | 91 | 4240 | 88 | 17/20 | ✅ | 96° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 10.4 | ✅ | 85 | 2939 | 78 | 17/20 | ✅ | 70° |

- GPU: RX 7900 XTX (24 GB), single-GPU benchmark at 64K context (-c 65536). "Fits 16 GB" (green check) = peak VRAM after 53K prompt ≤ 15.8 GB (leaves OS headroom on a 16 GB card).
- "Tests" (green check) = passed strict long-prompt verification at 16K / 30K / 53K tokens with no prompt cache; (red cross) = failed strict check, WMMA FA garbage, or OOM.
- On ROCm 212c (WMMA), 53K correctness was verified (ROCm FA kernel speed matches the ROCm tile build); runs exceeding 24 GB VRAM with FA off are marked OOM.
- Vulkan and tile = llama.cpp master b12f22d2f (tile = GGML_FA_NO_WMMA=1 patch for RDNA3 WMMA FA bug #30884); 212c = build 212c547fe.

## 16 GB VRAM + 32 GB RAM

**Single-GPU Models: up to 16 GB VRAM + 32 GB RAM (64K–200K context) — 2026-11-25**

| Model / quant (file size) | Engine, build & mode | Context | VRAM, GB | RAM, GB | Fits 16+32 | Code, t/s | Prompt, t/s | Gen, t/s | Tools | Tests | Junction |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Qwen3.6-35B-A3B UD-IQ3_XXS (13.6 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 15.6 | <1 | ✅ | 279 | 2825 | 223 | 20/20 | ✅ | 91° |
|  | llama.cpp • Vulkan, FA on | 64K | 13.9 | <1 | ✅ | 144 | 3005 | 139 | 20/20 | ✅ | 88° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 14.2 | <1 | ✅ | 114 | 2849 | 111 | 20/20 | ✅ | 92° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 14.3 | <1 | ✅ | 114 | 2849 | 111 | 20/20 | ❌ | 92° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 22.4 | <1 | ❌ | 108 | 2399 | 94 | 20/20 | ✅ | 92° |
|  | Strata • all experts in VRAM (no MTP) | 64K | 20.0 | 0.9 | ❌ | 143 | 1385 | 151 | 20/20 | ✅ | 85° |
|  | llama.cpp • Vulkan, FA on + MTP3 (q8_0 KV) | 200K | 17.3 | <1 | ❌ | 282 | 692 | 93 | 20/20 | ✅ | 92° |
| Qwen3.6-35B-A3B UD-IQ4_XS (17.5 GB) | llama.cpp • Vulkan, FA on + MTP3 • moe-cache 8 GB (RAM) | 64K | 14.0 | 18.0 | ✅ | 130 | 841 | 81 | 18/20 | ✅ | 74° |
|  | llama.cpp • Vulkan, FA on + MTP2 • moe-cache 7 GB (q8 KV) | 200K | 14.5 | 18.0 | ✅ | 92 | 650 | 60 | 18/20 | ✅ | 84° |
|  | llama.cpp • Vulkan, FA on + MTP3 (all in VRAM) | 64K | 19.8 | <1 | ❌ | 267 | 2922 | 213 | 20/20 | ✅ | 90° |
|  | Strata • 228/256 experts in VRAM + RAM | 64K | 24.0 | 15.6 | ❌ | 121 | 1194 | 130 | 20/20 | ✅ | 79° |
|  | llama.cpp • Vulkan, FA on + MTP3 (f16 KV) | 128K | 21.6 | <1 | ❌ | 270 | 690 | 148 | 20/20 | ✅ | 91° |
|  | llama.cpp • Vulkan, FA on + MTP3 (f16 KV, in VRAM) | 200K | 23.5 | <1 | ❌ | 271 | 690 | 112 | 20/20 | ✅ | 94° |
|  | llama.cpp • Vulkan, FA on + MTP3 (q8_0 KV) | 200K | 21.5 | <1 | ❌ | 267 | 688 | 90 | 20/20 | ✅ | 93° |
|  | llama.cpp • ROCm 212c, FA off | 64K | 23.3 | <1 | ❌ | 103 | 2500 | 90 | 19/20 | ✅ | 89° |
| Qwen3.6-35B-A3B UD-Q3_K_XL (15.8 GB) | llama.cpp • ROCm 212c, FA off | 64K | 20.0 | <1 | ❌ | 103 | 2540 | 90 | 18/20 | ✅ | 88° |
| Qwen3.6-35B-A3B UD-Q4_K_XL (21.0 GB) | llama.cpp • Vulkan, FA on + MTP3 • moe-cache 8 GB (RAM) | 64K | 14.2 | 22.0 | ✅ | 64 | 608 | 51 | 18/20 | ✅ | 75° |
|  | llama.cpp • Vulkan, FA on (all in VRAM) | 64K | 22.5 | <1 | ❌ | 131 | 3382 | 127 | 19/20 | ✅ | 88° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 22.8 | <1 | ❌ | 106 | 3220 | 103 | 19/20 | ✅ | 89° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 22.9 | <1 | ❌ | 105 | 3093 | 103 | 19/20 | ❌ | 89° |
|  | Strata • 153/256 experts in VRAM + RAM | 64K | 24.1 | 19.9 | ❌ | 100 | 679 | 101 | 20/20 | ✅ | 85° |
|  | Strata • 148/256 experts in VRAM + RAM | 128K | 24.0 | 19.6 | ❌ | 92 | 575 | 99 | 18/20 | ✅ | 80° |
| Gemma 4 26B-A4B UD-IQ4_XS (13.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 15.6 | <1 | ✅ | 257 | 2777 | 195 | 15/20 | ✅ | 90° |
|  | llama.cpp • Vulkan, FA on | 64K | 15.1 | <1 | ✅ | 127 | 2784 | 123 | 15/20 | ✅ | 97° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 15.3 | <1 | ✅ | 91 | 2488 | 89 | 15/20 | ✅ | 102° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 15.4 | <1 | ✅ | 91 | 2488 | 89 | 15/20 | ✅ | 107° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 24.3 | <1 | ❌ | 82 | 1257 | 74 | 15/20 | ✅ | 94° |
| Gemma 4 26B-A4B UD-Q4_K_XL (17.0 GB) | llama.cpp • Vulkan, FA on + MTP3 • n-cpu-moe 10 (RAM) | 64K | 14.7 | 6.0 | ✅ | 112 | 1059 | 94 | 17/20 | ✅ | 69° |
|  | llama.cpp • Vulkan, FA on + MTP3 (all in VRAM) | 64K | 18.9 | <1 | ❌ | 261 | 2909 | 214 | 15/20 | ✅ | 91° |
|  | llama.cpp • Vulkan, FA on (all in VRAM) | 64K | 18.3 | <1 | ❌ | 125 | 3073 | 121 | 16/20 | ✅ | 88° |
| GLM-4.7-Flash 30B UD-Q3_K_XL (13.0 GB) | llama.cpp • Vulkan, FA on • n-cpu-moe 10 (10 layers in RAM) | 64K | 14.5 | 3.5 | ✅ | 77 | 910 | 72 | 18/20 | ✅ | 89° |
|  | llama.cpp • Vulkan, FA on | 64K | 16.7 | <1 | ❌ | 134 | 1461 | 116 | 20/20 | ✅ | 99° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 17.0 | <1 | ❌ | 89 | 1265 | 82 | 20/20 | ✅ | 97° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 17.0 | <1 | ❌ | 89 | 1265 | 82 | 20/20 | ✅ | 105° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 19.9 | <1 | ❌ | 60 | 1435 | 32 | 20/20 | ✅ | 108° |
| Ornith-1.5-35B-A3B Q4_K_M (20.5 GB) | llama.cpp • Vulkan, FA on • moe-cache 8 GB (in RAM) | 64K | 11.6 | 21.0 | ✅ | 42 | 656 | 37 | 20/20 | ✅ | 75° |
|  | llama.cpp • Vulkan, FA on (all in VRAM) | 64K | 21.6 | <1 | ❌ | 140 | 3284 | 136 | 19/20 | ✅ | 88° |
| Inkling-2-Mini 26B UD-Q4_K_XL (19.0 GB) | Strata • DSpark Block-8, FP8 KV | 64K | 20.7 | 4.3 | ❌ | 66 | 1943 | 75 | 16/20 | ✅ | 89° |
|  | Strata • DSpark Block-8 (14.6 GB cache) | 128K | 23.6 | 3.7 | ❌ | 67 | 1876 | 75 | 16/20 | ✅ | 87° |
| Qwen3.8-Flash-Next Gyro-S 80B TQ1_0 (55 GB) | Strata • MTP (hit 99.4%) | 64K | 23.9 | 31.3 | ❌ | 148 | 3127 | 87 | 19/20 | ✅ | 86° |
| Qwen3.8-Flash-Next Coder 80B IQ1_M (58 GB) | Strata • MTP (hit 91.9%) | 128K | 24.2 | 36.1 | ❌ | 143 | 3418 | 93 | 20/20 | ❌ | 89° |
| Qwen3.8-Flash-Next 80B GSQ-RCO IQ3_S (84 GB) | Strata • DFlash2 (hit 95.0%) | 128K | 23.9 | 55.1 | ❌ | 120 | 3250 | 80 | 20/20 | ✅ | 87° |
| LFM2.5-24B-A2B Q4_K_M (13.8 GB) | llama.cpp • Vulkan, FA on | 64K | 15.5 | <1 | ✅ | 223 | 4950 | 212 | 17/20 | ✅ | 89° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 15.8 | <1 | ❌ | 171 | 3639 | 166 | 17/20 | ✅ | 92° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 15.9 | <1 | ❌ | 171 | 3639 | 166 | 17/20 | ❌ | 92° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 21.1 | <1 | ❌ | 165 | 3978 | 139 | 17/20 | ❌ | 94° |
| Qwen3.8-27B UD-IQ3_XXS (11.8 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 15.5 | <1 | ✅ | 114 | 805 | 78 | 19/20 | ✅ | 67° |
|  | llama.cpp • Vulkan, FA on | 64K | 14.4 | <1 | ✅ | 50 | 839 | 49 | 19/20 | ✅ | 67° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 14.8 | <1 | ✅ | 43 | 620 | 42 | 19/20 | ✅ | 71° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 15.1 | <1 | ✅ | 43 | 620 | 42 | 19/20 | ❌ | 88° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 16.8 | <1 | ❌ | 40 | 545 | 35 | 19/20 | ✅ | 101° |
| Qwen3.8-27B UD-IQ4_XS (14.8 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 18.6 | <1 | ❌ | 118 | 858 | 82 | 19/20 | ✅ | 82° |
|  | llama.cpp • ROCm 212c, FA off + MTP3 | 64K | 24.4 | <1 | ❌ | 100 | 735 | 27 | 19/20 | ✅ | 89° |
| Gemma 4 12B Q8_0 (12.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 14.5 | <1 | ✅ | 161 | 1634 | 129 | 18/20 | ✅ | 86° |
|  | llama.cpp • Vulkan, FA on | 64K | 13.9 | <1 | ✅ | 52 | 1658 | 52 | 18/20 | ✅ | 101° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 14.3 | <1 | ✅ | 48 | 1029 | 48 | 18/20 | ✅ | 102° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 14.4 | <1 | ✅ | 48 | 1029 | 48 | 18/20 | ✅ | 91° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 24.2 | <1 | ❌ | 45 | 604 | 41 | 18/20 | ✅ | 97° |
| Ornith-1.5-9B Q8_0 (9.5 GB) | llama.cpp • Vulkan, FA on + MTP3 | 64K | 11.5 | <1 | ✅ | 176 | 2825 | 143 | 18/20 | ✅ | 87° |
|  | llama.cpp • Vulkan, FA on | 64K | 10.6 | <1 | ✅ | 78 | 3075 | 76 | 18/20 | ✅ | 77° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 10.7 | <1 | ✅ | 76 | 1791 | 74 | 18/20 | ❌ | 91° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 10.8 | <1 | ✅ | 76 | 1791 | 74 | 18/20 | ❌ | 84° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 19.2 | <1 | ❌ | 72 | 1802 | 66 | 18/20 | ✅ | 90° |
| Qwen3.5-9B Q8_0 (9.5 GB) | llama.cpp • Vulkan, FA on | 64K | 10.6 | <1 | ✅ | 77 | 3012 | 73 | 19/20 | ✅ | 98° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 10.7 | <1 | ✅ | 72 | 1682 | 69 | 19/20 | ❌ | 96° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 10.8 | <1 | ✅ | 72 | 1682 | 69 | 19/20 | ❌ | 97° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 19.2 | <1 | ❌ | 73 | 1766 | 62 | 19/20 | ✅ | 104° |
| Nemotron-3.5-Bolt-E4B UD-Q6_K_XL (5.2 GB) | llama.cpp • Vulkan, FA on | 64K | 6.3 | <1 | ✅ | 110 | 6499 | 107 | 17/20 | ✅ | 89° |
|  | llama.cpp • ROCm tile (NO_WMMA), FA on | 64K | 6.5 | <1 | ✅ | 91 | 4240 | 88 | 17/20 | ✅ | 97° |
|  | llama.cpp • ROCm 212c (WMMA), FA on | 64K | 6.5 | <1 | ✅ | 91 | 4240 | 88 | 17/20 | ✅ | 96° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 | 64K | 10.4 | <1 | ✅ | 85 | 2939 | 78 | 17/20 | ✅ | 70° |
| Mistral-Small-3.1-24B Q4_K_M (14.3 GB) | llama.cpp • Vulkan, FA on • -ngl 28, q8_0 KV (12 layers in RAM) | 64K | 13.5 | 5.5 | ✅ | 11 | 430 | 9 | 0/20 | ✅ | 70° |
|  | llama.cpp • Vulkan, FA on • -ngl 999, q8_0 KV (all in VRAM) | 64K | 19.4 | <1 | ❌ | 50 | 996 | 47 | 0/20 | ❌ | 82° |
| QwQ-32B Q4_K_M (19.9 GB) | llama.cpp • Vulkan, FA on • -ngl 38, q8_0 KV (26 layers in RAM) | 64K | 16.5 | 11.0 | ❌ | 6.1 | 30 | 4.9 | 12/20 | ✅ | 63° |
|  | llama.cpp • Vulkan, FA on • -ngl 999, q8_0 KV (all in VRAM) | 64K | 24.5 | 3.4 | ❌ | 25 | 130 | 14 | 12/20 | ✅ | 81° |
| DeepSeek-R1-Distill-Qwen-32B Q4_K_M (19.9 GB) | llama.cpp • Vulkan, FA on • -ngl 36, q8_0 KV (28 layers in RAM) | 64K | 15.7 | 4.2 | ✅ | 5.8 | 58 | 4.6 | 0/20 | ✅ | 64° |
|  | llama.cpp • Vulkan, FA on • -ngl 999, q8_0 KV (all in VRAM) | 64K | 24.5 | 3.5 | ❌ | 25 | 105 | 14 | 0/20 | ✅ | 75° |

- All tests run on a single GPU (RX 7900 XTX, 24 GB). "Fits 16+32" (green check) = peak VRAM after ≥53K prompt ≤ 15.8 GB and system RAM ≤ 24 GB (≥8 GB left for OS).
- "Tests" (green check) = passed strict long-prompt verification up to 53K–192K tokens with coherent output; (red cross) = failed strict check, WMMA FA garbage, or OOM.
- On ROCm 212c (WMMA), 53K correctness was verified (ROCm FA kernel speed matches the ROCm tile build); runs exceeding 24 GB VRAM with FA off are marked OOM.
- Key takeaway: 26B–35B MoE models (Qwen3.6 17.5–21 GB, Gemma 4 26B 17 GB, GLM-4.7-Flash) with RAM expert offload deliver 64–130 t/s inside ≤14.7 GB VRAM,
-   while dense 24B–32B models (Mistral-24B, QwQ-32B, DeepSeek-R1-32B) drop 4–5x to 5.8–11 t/s when layers are offloaded to system RAM.

## Strata: other models

**Strata 0.2.21.1 Benchmarks on 1–2x RX 7900 XTX (24–48 GB VRAM + 64 GB DDR5) — 2026-11-25**

| Model / quant (size) | Engine, mode & expert cache | GPUs / Ctx | VRAM, GB | RAM, GB | Code, t/s | Chat, t/s | Prompt 53K | Gen 53–100K | Tools | Needle 122–236K | Tests | Junction |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Qwen3.8-Flash-Next 80B-A3B GSQ-RCO IQ3_S (84 GB) | Strata • DFlash2 (K=15, hit 99.4%) | 2x / 128K | 24.1 / 24.0 | 54.0 | 126 | 74 | 4434 | 65 / 59 | 20/20 | 3/3 (122K) | ✅ | 73° |
|  | Strata • DFlash2 (K=15, hit 98.5%) | 2x / 256K | 24.2 / 24.0 | 53.8 | 130 | 73 | 4003 | 59 / 68 | 19/20 | 3/3 (236K) | ✅ | 79° |
|  | Strata • DFlash2 (K=15, hit 95.0%) | 1x / 128K | 23.9 | 55.1 | 120 | 72 | 3250 | 68 / 63 | 20/20 | 3/3 (122K) | ✅ | 87° |
|  | llama.cpp • ROCm 212c, FA off -ub 256 + MTP3 (RPC) | 4x / 64K | 24.4/18.4 + RPC | 29.0 | 68 | 44 | 1069 | 44 | 20/20 | clean 53K | ✅ | 91° |
| Qwen3.8-Flash-Next 80B-A3B GSQ-RCO Q2_0 (66 GB) | Strata • MTP (hit 99.9%) | 2x / 128K | 23.9 / 20.1 | 46.5 | 103 | 76 | 5153 | 50 / 50 | 19/20 | 3/3 (122K) | ✅ | 70° |
| Qwen3.8-Flash-Next Gyro-S 80B-A3B TQ1_0 (55 GB) | Strata • MTP (hit 99.4%) | 1x / 64K | 23.9 | 31.3 | 148 | 70 | 3127 | 87 | 19/20 | clean 53K | ✅ | 86° |
|  | Strata • MTP (hit 100.0%) | 2x / 128K | 24.1 / 11.4 | 33.1 | 138 | 52 | 4001 | 67 | 19/20 | clean 53K | ✅ | 79° |
| Qwen3.8-Flash-Next Coder 80B GSQ-RCO IQ1_M (58 GB) | Strata • MTP (hit 91.9%) | 1x / 128K | 24.2 | 36.1 | 143 | 98 | 3418 | 93 / 93 | 20/20 | 1/3 (122K) | ❌ | 89° |
|  | Strata • MTP (hit 99.3%) | 2x / 128K | 24.1 / 10.9 | 37.5 | 110 | 87 | 3785 | 84 / 76 | 20/20 | 1/3 (122K) | ❌ | 81° |
| Swift 1.5 80B-A3B GSQ-RCO IQ3_S (84 GB) | Strata • MTP (hit 97.8%) | 2x / 128K | 24.1 / 24.0 | 53.9 | 103 | 83 | 3471 | 95 / 67 | 20/20 | 3/3 (122K) | ✅ | 70° |
| Tencent Hy4-Flash 220B-A12B SQ-64 (130 GB) | Strata • DFly2 (K=7, 15+27 layers + SSD stream) | 2x / 128K | 24.3 / 23.2 | 17.7 | 87 | 28 | 466 | 13 (48 needle) | 20/20 | 3/3 (119K) | ✅ | 87° |
| Qwen3.8-Flash-Next 80B-A3B Unsloth UD-Q4_K_XL (111 GB) | Strata • DFlash2 (SSD spill, hit 73.6%) | 2x / 128K | 0.1 / 24.1 | 56.6 | 24 | 26 | 1247 | 25 / 26 | 20/20 | 3/3 (122K) | ❌ | 71° |
|  | llama.cpp • ROCm 212c, FA on + MTP3 (RPC) | 4x / 64K | 21.3/22.2/23.0/21.8 | 4.0 | 66 | 43 | 1075 | 43 | 20/20 | clean 53K | ✅ | 92° |
| Inkling-2-Mini 26.4B-A3.4B UD-Q4_K_XL (19 GB) | Strata • DSpark Block-8 (EP2 p2p, all experts in VRAM) | 2x / 128K | 20.6 / 8.0 | 4.5 | 65 | 72 | 2704 | 45 / 36 | 18/20 | 3/3 (106K) | ✅ | 92° |
|  | Strata • DSpark Block-8, FP8 KV | 1x / 64K | 20.7 | 4.3 | 66 | 75 | 1943 | 56 / 39 | 16/20 | clean 46K | ✅ | 89° |
|  | Strata • DSpark Block-8 (14.6 GB cache) | 1x / 128K | 23.6 | 3.7 | 67 | 75 | 1876 | 40 / 28 | 16/20 | clean 88K | ✅ | 87° |
|  | llama.cpp • ROCm 212c, FA on (no DSpark) | 2x / 64K | 24.3 / 2.1 | <1 | 16 | 15 | 554 | 15 | 17/20 | clean 53K | ✅ | 78° |
| Qwen3.6-35B-A3B UD-IQ3_XXS (13.6 GB) | Strata • all experts in VRAM (no MTP) | 1x / 64K | 20.0 | 0.9 | 143 | 151 | 1385 | 74 / 35 | 20/20 | clean 53K | ✅ | 85° |
| Qwen3.6-35B-A3B UD-IQ4_XS (17.5 GB) | Strata • 228/256 experts in VRAM + RAM | 1x / 64K | 24.0 | 15.6 | 121 | 130 | 1194 | 66 / 30 | 20/20 | clean 53K | ✅ | 79° |
| Qwen3.6-35B-A3B UD-Q4_K_XL (21.0 GB) | Strata • 153/256 experts in VRAM + RAM | 1x / 64K | 24.1 | 19.9 | 100 | 101 | 679 | 53 / 33 | 20/20 | clean 53K | ✅ | 85° |
|  | Strata • 148/256 experts in VRAM + RAM | 1x / 128K | 24.0 | 19.6 | 92 | 99 | 575 | 30 / 13 | 18/20 | clean 100K | ✅ | 80° |
| Qwen3.6-35B-A3B Q8_0 (38.0 GB) | Strata • no embedded MTP | 2x / 128K | 24.1 / 23.3 | 33.6 | 68 | 68 | 820 | 25 / 13 | 20/20 | 3/3 (122K) | ✅ | 85° |
|  | llama.cpp • Vulkan, FA on + MTP3 | 2x / 64K | 19.2 / 19.8 | <1 | 178 | 148 | 4065 | 148 | 20/20 | clean 53K | ✅ | 88° |

- Engine: Strata 0.2.21.1 (build 0.1.68-linux-x86_64-hip-rx7900), GPU: 1x or 2x AMD Radeon RX 7900 XTX (24 GB), CPU: Ryzen 9 7950X3D, RAM: 64 GB DDR5.
- RPC (4x) mode: linked to a second identical PC (Ryzen 9 7950X3D, 2x RX 7900 XTX 24 GB, 64 GB DDR5; 96 GB VRAM total) over a direct USB4 cable (thunderbolt-net, ~14 Gbps).
- "Tests" (green check) = passed strict long prompts up to 53K–100K and 3/3 needle-in-a-haystack retrieval at 119K–236K tokens with no errors.
- Qwen3.8-Flash-Next Coder IQ1_M (extreme 1-bit quant, 58 GB) hits 143 t/s code generation and 20/20 tool calls on 1 GPU, but retrieved 1/3 needles at 122K (marked with red cross).
- On 80B-A3B GSQ-RCO IQ3_S / Q2_0, Gyro-S and Swift 1.5, Strata on 1–2 GPUs delivers 103–148 t/s (2x faster than 4 GPUs over llama.cpp RPC) and handles 256K context.
- On 220B-A12B Tencent Hy4-Flash (130 GB), Strata with NVMe SSD tiering and DFly2 drafter reaches 87 t/s on code and passes 3/3 needle retrieval at 119K tokens.
