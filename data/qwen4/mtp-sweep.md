# Qwen4-35B-A3B UD-IQ4_XS, MTP draft sweep (2026-12-04)

llama.cpp master 1579b02, Vulkan, one RX 7900 XTX, `-c 262144 -fa on -ctk q8_0 -ctv q8_0`, draft `mtp-Qwen4-35B-A3B-Q8_0.gguf` (`-ctkd q8_0 -ctvd q8_0`).
Prompts: "Write a 400-word story about a lighthouse." / "Write a Python function merge_intervals with type hints, docstring and five pytest tests.", `max_tokens` 500, temperature 0. Decode tok/s from server `timings.predicted_per_second`; acceptance = last `draft acceptance` line of the server log. Raw server logs were not kept; this is the run summary.

| spec | story tok/s | code tok/s | acceptance story / code |
|---|---|---|---|
| none (ctx 262144) | 102.2 | – | – |
| none (ctx 32768) | 101.7 | – | – |
| ngram-simple | 103.0 | 100.4 | – / 0.273 |
| draft-mtp, n-max 1 | 40.0 | 46.6 | 0.634 / 0.912 |
| draft-mtp, n-max 2 | 35.2 | 48.1 | 0.421 / 0.762 |
| draft-mtp, n-max 3 | 28.7 | 42.5 | 0.277 / 0.578 |
