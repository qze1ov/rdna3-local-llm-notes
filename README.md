# rdna3-local-llm-notes

Benchmarks and working configs for running local LLMs on **2× AMD Radeon RX 7900 XTX (RDNA3, gfx1100)** per host, two identical hosts linked over USB4.
Engines: stock llama.cpp (HIP and Vulkan), the patched [stew675/llama-cpp-rdna-boosts](https://github.com/stew675/llama-cpp-rdna-boosts) fork, Strata and Magnitude.
Focus: decode speed, prompt processing, **long context (256K → 1M)**, quant quality and multi-user throughput.

Русская версия: [README.ru.md](README.ru.md)

> All numbers come from our own runs (November 2026). Each table says whether it shows **medians** (6 samples, interleaved controls) or **single runs**. Raw logs are in [`data/`](data/).

## TL;DR: what we actually run

| Use case | Config | Speed (decode) | Context | Checked |
|---|---|---|---|---|
| One user, best quality | Qwen3.6-35B-A3B **Q8_0**, 2 GPUs, rdna-boosts `-sm tensor` + MTP n=3 | **218 tok/s** (short), 172 @ 98K, 123 @ 243K | 256K native | needle 3/3 @ 239K, reasoning 6/6 @ 238K, 22.0 GB/GPU |
| Several agents in parallel | 2 instances of Qwen3.6 **UD-IQ4_XS**, one per GPU, Vulkan + MTP n=3 | ~170 per instance; **289 aggregate @ 2 streams, 376 @ 4** | 256K each | needle 3/3 @ 239K, 22.5 GB |
| Strongest model up to 256K | Qwen3.8-Flash-Next GSQ-RCO **IQ3_S** (83.6 GB) in **Strata**, 2 GPUs, experts in RAM | 74 (prose) / 126 (code) | 256K | needle 3/3 @ 236K, reasoning 6/6 @ 229K |
| 512K | Flash-Next IQ3_S, rdna-boosts, 2 GPUs, `-ncmoe 40`, YaRN ×2, no MTP | 22–47 | 512K | needle 3/3 @ 489K, reasoning **6/6** @ 475K |
| 1M | Qwen3.6 Q8_0, rdna-boosts, 2 GPUs, YaRN ×4 | 46–52 | 1M | needle 3/3 @ 1.03M (cold prefill 61 min) |
| 1M, faster reading | Flash-Next IQ3_S, rdna-boosts, `-ncmoe 48`, `GGML_CUDA_SLAB_RESERVE_MIB=1536` | 15–16 | 1M | needle 3/3 @ 1.03M (cold prefill 25 min) |

## Hardware & software

- Per host: Ryzen 9 7950X3D, 64 GB DDR5 (≈60 GB usable), 2× RX 7900 XTX 24 GB (Sapphire NITRO+ Vapor-X capped at 305 W, MSI Gaming Trio Classic capped at 261 W), NVMe, Jonsbo D500 case, AIO 360 mm on the CPU.
- The two hosts are identical and connected with a USB4 network link (used for RPC and model copies, ~875 MB/s).
- Ubuntu 26.04, kernel 7.0.0-44, ROCm 7.1.0 (Ubuntu packages, `libamdhip64-7 7.1.0-0ubuntu2`), Mesa RADV 26.0.8.
- Builds:
  - stock HIP llama.cpp `212c547fe`: `-DGGML_HIP=ON -DAMDGPU_TARGETS=gfx1100 -DGGML_HIP_GRAPHS=ON -DGGML_HIP_NO_VMM=ON`;
  - Vulkan llama.cpp `b12f22d2f`;
  - rdna-boosts release `v18-919794500-r368` (19 patches on `919794500`), HIP + RCCL, gfx1100;
  - Strata 0.2.21 (engine 0.1.67/0.1.68), Magnitude 0.3.7.
- Defaults unless noted: `-fa on`, KV cache `q8_0`, `--jinja --reasoning-budget 0` (thinking off), `--parallel 1`.
- rdna-boosts on gfx1100 always runs with `GGML_CUDA_MMB_RDNA3=0`, which restores prompt speed. `GGML_CUDA_ALLREDUCE=ce` is added for `-sm tensor` with MoE experts in RAM.

## Results

### 1. Engines: Qwen3.6-35B-A3B UD-IQ3_XXS, 1 GPU (medians)

`bench.py` medians, 128K window, MTP n=3 where available.

| Engine | Decode tok/s | Prompt 4K | Prompt 32K | TTFT ms |
|---|---|---|---|---|
| Vulkan + MTP (control) | 196–207 | ~2850 | ~2870 | ~155 |
| HIP stock + MTP | 139 | 3428 | 3406 | 112 |
| rdna-boosts + MTP | **206** | 3309 | 2979 | 100 |
| rdna-boosts, no MTP | 161 | **3502** | 3221 | 95 |
| Magnitude 0.3.7 (Vulkan, no draft) | 37 | 1270 | 1370 | 388 |

Vulkan + MTP and rdna-boosts + MTP are equal within noise on one GPU. Magnitude is ~5.5× slower on this hardware.

### 2. Qwen3.6-35B-A3B Q8_0, 2 GPUs (medians)

128K window. The Vulkan control was re-run between every variant: 84.8–85.5 tok/s every time. Hotspot ≤ 87 °C.

| Config | Decode | Prompt 4K | Prompt 32K | TTFT ms |
|---|---|---|---|---|
| Vulkan `-sm layer` | 85 | 3290 | 4150 | 154 |
| HIP stock `-sm layer` | 74 | 3360 | **5212** | 126 |
| HIP stock `-sm tensor` | 92 | 3302 | 4096 | 253 |
| rdna-boosts `-sm tensor` | 152 | 3344 | 4110 | 141 |
| **rdna-boosts `-sm tensor` + MTP n=3** | **218** | 3084 | 3695 | 142 |
| Vulkan `-sm layer` + MTP n=3 | 120 | 2837 | 3274 | 179 |

### 3. Qwen3.8-Flash-Next IQ3_S (83.6 GB): Strata vs llama.cpp (medians)

2 GPUs, 128K window, experts partly in system RAM. Strata was the control, run 3 times: 73.2–74.7 tok/s.

| Engine | Decode | Prompt 4K | Prompt 32K | TTFT ms |
|---|---|---|---|---|
| **Strata** | **74** | **1456** | **3310** | 529 |
| rdna-boosts `-ncmoe 36` | 55 | 1055 | 1457 | 296 |
| rdna-boosts `-ncmoe 36` + adaptive MTP + ngram | 64 | 863 | 1248 | 532 |

On code-rewrite prompts (`strata_speed.py`), Strata decodes at 126 tok/s: its draft model accepts many more tokens on code. llama.cpp is only needed for windows above 256K.

### 4. Parallel requests (single runs, ~1.2K prompt, 512 output)

| Streams | 2× IQ4_XS (one per GPU, Vulkan + MTP): total / per stream | Q8 2 GPUs + MTP (4 slots) | Q8 2 GPUs, no MTP |
|---|---|---|---|
| 1 | 140 / 162 | 192 / **219** | 134 / 146 |
| 2 | **289** / 178 | 223 / 142 | 190 / 112 |
| 4 | **376** / 126 | 280 / 101 | 264 / 92 |

With one user, Q8 across both GPUs is both faster and more accurate. With 2 or more concurrent agents, two independent instances give ~30% more throughput.

### 5. Quant quality: Qwen3.6-35B-A3B vs Q8_0

KLD is measured against Q8_0 logits (stock HIP, `-c 512`, 80 chunks). Text: English Wikipedia (wikitext-2) and C++/Python source code. HumanEval: pass@1, temperature 0, thinking off.

| Quant | Size | Mean KLD wiki / code | Same top-1 wiki / code | HumanEval |
|---|---|---|---|---|
| UD-IQ3_XXS | 13.2 GB | 0.088 / 0.059 | 87.5% / 95.7% | 95.7% |
| UD-Q3_K_XL | 16.8 GB | 0.043 / 0.027 | 91.1% / 97.1% | 95.1% |
| UD-IQ4_XS | 17.7 GB | 0.033 / 0.022 | 91.9% / 97.5% | 98.2% |
| UD-Q4_K_XL | 22.4 GB | **0.013 / 0.009** | 95.1% / 98.3% | 96.3% |
| Q8_0 | 36.9 GB | reference | — | 96.3% |

HumanEval is saturated for this model (and likely in its training data), so its ±2% differences are noise. KLD is the useful signal: IQ4_XS sits 2.7× closer to Q8 than IQ3_XXS for +4.5 GB.

### 6. Long context

**Needle (3 facts at 10/50/90% depth) and strict long-prompt checks:**

| Model / config | Context | Prompt tokens | Needle | Cold prefill | Follow-up question | Decode |
|---|---|---|---|---|---|---|
| Qwen3.6 UD-IQ4_XS, 1 GPU, Vulkan + MTP | 256K | 239K | 3/3 | ~7 min | 2 s | 67–89 |
| Qwen3.6 Q8, 2 GPUs, rdna `-sm tensor` + MTP | 256K | 239K | 3/3 | ~4 min | 4 s | 87–124 |
| Qwen3.6 Q8, 2 GPUs, YaRN ×2 | 512K | 505K | 3/3 | 15 min | 8 s | 61–71 |
| Qwen3.6 Q8, 2 GPUs, YaRN ×4 | 1M | 1.03M | 3/3 | 61 min | 15 s | 46–52 |
| Qwen3.6 UD-IQ3_XXS, 1 GPU, YaRN ×2 | 512K | 517K | strict OK | 29 min | — | 57 |
| Flash-Next IQ3_S, Strata | 256K | 236K | 3/3 | 60 s | 4–5 s | 57–74 |
| Flash-Next IQ3_S, rdna `-ncmoe 40`, YaRN ×2 | 512K | 489K | 3/3 | 11 min | 4 s | 22–27 |
| Flash-Next IQ3_S, rdna `-ncmoe 48`, YaRN ×4 | 1M | 1.03M | 3/3 | 25 min | 6 s | 15–16 |

**Harder than a needle** ([`lc_reason.py`](scripts/lc_reason.py)). Six questions per run:
- three 3-hop chains (person → department → building → city);
- counting 11 events among 9 look-alike distractors;
- the latest of 3 value updates;
- an absent fact, where the correct answer is "no data".

| Model | ~120K | ~240K | ~490K |
|---|---|---|---|
| Flash-Next (Strata 256K / llama.cpp 512K) | 6/6 | 6/6 | **6/6** |
| Qwen3.6 Q8, 2 GPUs (256K + MTP / 512K YaRN) | 6/6 | 6/6 | 5/6 (counted 9 instead of 11) |

Takeaways:
- Up to 256K both models pass everything.
- At ~500K the first failure is aggregation, on Qwen with YaRN.
- Flash-Next keeps prompt speed at depth thanks to its sparse attention: ~700 tok/s incremental at 500K, against ~290 for Qwen.

### 7. What did not work

- **GLM-5.3-Flash UD-IQ2_XXS (95 GB)** does not fit 48 GB VRAM + 60 GB RAM on one host.
  - rdna-boosts default (`--host-experts pinned`): `PINNED HOST ALLOCATION FAILED`, then OOM.
  - rdna-boosts `--host-experts pool`: ~5 tok/s, and the server crashes on a 4K prompt.
  - Over **RPC on 4 GPUs** (`-fit on`): loads, but the expert cache gets disabled. Result: **10–11 tok/s**, 140–200 tok/s prompt, and a wrong answer on the code task.
  - Magnitude: `LoadFailed: allocation requires 8695361536 bytes; 4294967292 bytes available`. RADV caps a single buffer at 4 GiB.
- **Flash-Next with MTP at 512K** is slower than without it. The draft plus its KV pushes 4 more expert layers to RAM: prompt 620–700 instead of ~830, decode 17–33 instead of 22–47.
- **Flash-Next over llama.cpp RPC on 4 GPUs** (all experts in VRAM, earlier test): 66–68 tok/s on code, against 126 in Strata on a single host.

### 8. Earlier results: 64K window, many models

Before the work above we ran ~30 models at 64K on stock HIP `212c547fe`, Vulkan `b12f22d2f` and Strata 0.2.21.1 (f16 KV, single runs, not medians). Full tables, including what fits **16 GB VRAM** and **16 GB VRAM + 32 GB RAM**, tool-calling scores and Strata on other models: [docs/results-64k.md](docs/results-64k.md). Raw logs: [data/early-64k/](data/early-64k/) (log text is partly in Russian).

Highlights (code decode, tok/s; all passed long-prompt checks and needle):

| Model / quant | Engine | GPUs / ctx | Code | Prompt | Tools |
|---|---|---|---|---|---|
| Qwen3.6-35B-A3B UD-IQ3_XXS | Vulkan + MTP3 | 1 / 64K | 279 | 2825 | 20/20 |
| Qwen3.6-35B-A3B UD-IQ4_XS | Vulkan + MTP3 | 1 / 64K | 267 | 2922 | 20/20 |
| Qwen3.6-35B-A3B UD-IQ4_XS, 8 GB expert cache in RAM | Vulkan + MTP3 | 1 / 64K, 14 GB VRAM | 130 | 841 | 18/20 |
| Qwen3.6-35B-A3B Q8_0 | Vulkan + MTP3 | 2 / 64K | 178 | 4065 | 20/20 |
| Qwen3.8-Flash-Next 80B-A3B IQ3_S | Strata, DFlash2 | 2 / 256K | 130 | 4003 | 19/20 |
| Qwen3.8-Flash-Next Gyro-S TQ1_0 | Strata, MTP | 1 / 64K | 148 | 3127 | 19/20 |
| Swift 1.5 80B-A3B IQ3_S | Strata, MTP | 2 / 128K | 103 | 3471 | 20/20 |
| Tencent Hy4-Flash 220B-A12B SQ-64 (130 GB) | Strata, layers + SSD streaming | 2 / 128K | 87 | 877 | 20/20 |
| Qwen3.8-Flash-Next IQ3_S | llama.cpp RPC, 2 hosts | 4 / 64K | 68 | 1069 | 20/20 |
| Llama-3.3-70B Q5_K_M | llama.cpp RPC, 2 hosts | 4 / 64K | 14 | 536 | 17/20 |

Takeaways from that round: Vulkan was ~25% faster than stock HIP and immune to the WMMA FA bug; 26B–35B MoE with an expert cache run at 64–130 tok/s in 16 GB VRAM + 32 GB RAM while dense 24B–32B drop to 6–11; Strata on one host ran 80B MoE about twice as fast as llama.cpp RPC on 4 GPUs.

## Known issues (gfx1100)

- **Garbage output with FA on the HIP WMMA path** at some prompt lengths: `//////`, `??????` or `3333…` from the first token. The failing lengths form non-monotone bands and move between commits and runs.
  - Vulkan and the tile kernel are clean.
  - rdna-boosts r368 is clean in our tests: 8K–114K, 260K, 539K, 1.03M.
  - Upstream issue: [ggml-org/llama.cpp#30884](https://github.com/ggml-org/llama.cpp/issues/30884).
  - **Bisected:** the first bad commit is `278a89cb7` "CUDA/HIP: Refactor the use of _sync warp primitives" (#31617, 2026-11-15). Its parent `dd099a6bf` gives 0/58 bad lengths (29 lengths × 2 GPUs), `278a89cb7` gives 36/58 and `212c547fe` gives 28/58. A plain revert on `212c547fe` conflicts.
- **1M on rdna-boosts:** a 25 MiB allocation can fail because the movable-boundary slab holds the VRAM. Fix: `GGML_CUDA_SLAB_RESERVE_MIB=1536` plus more `-ncmoe`.
- **A leftover `llama-server` in VRAM** silently pushes the next job to CPU. One example: `llama-perplexity` ran 25 min with 0% GPU busy. Always check VRAM ≈ 26 MB before a run.
- **Thermals:** long prefills on 2 GPUs push the hotspot of card 0 to 95–99 °C with power caps of 305/261 W. Fan layout, RPM sweeps and the anti-beat curves: [docs/cooling.md](docs/cooling.md).

## Methodology

Adapted from [sybil-solutions/inference-optimisation-skill](https://github.com/sybil-solutions/inference-optimisation-skill) (MIT):
- theoretical ceiling first;
- one change at a time;
- **6 samples, medians**;
- a control re-run before and after each candidate — a change is accepted only if it beats both neighbouring controls;
- correctness gates: strict long-prompt check, needle 3/3, code task;
- every result goes to a ledger.

Single-run sweeps are labelled as such and used only for screening.

## Reproduce

```bash
# speed medians against an OpenAI-compatible server (config examples in scripts/runners/)
python3 scripts/bench.py run configs/NAME.json --skip-cN
# strict long-prompt check: N list items, ~27 tokens each
python3 scripts/longcheck.py 8090 100 245
# needle, 3 facts, one question per request with a cached prefix
python3 scripts/needle.py 8090 8300
# harder long-context questions
python3 scripts/lc_reason.py 8090 8250
# parallel streams
python3 scripts/conc.py tag http://127.0.0.1:8091,http://127.0.0.1:8092 1 2 4
```

Full launch commands for every row are in [`scripts/runners/`](scripts/runners/). Hostnames and IPs are replaced with `HOST_A` / `HOST_B`.

## Layout

```
scripts/          test scripts (stdlib-only Python + bash)
scripts/runners/  exact launch scripts used for the tables
data/raw/         raw logs per host (hostA-*, hostB-*)
data/bench/       bench.py ledgers (JSONL)
data/early-64k/   raw logs of the earlier 64K round
docs/             full 64K tables, cooling notes
```

## License

Scripts: MIT ([LICENSE](LICENSE)). `bench.py`, `queue.sh` and `mem.sh` come from inference-optimisation-skill (MIT, see [scripts/LICENSE-inference-optimisation](scripts/LICENSE-inference-optimisation)). Data and text: CC BY 4.0.
