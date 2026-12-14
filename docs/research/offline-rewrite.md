# Offline rewrite evaluation (ENT-023)

December 12, 2026. Apple M4 Pro, 24 GiB, arm64. This is the only hardware tested. The sample is a selection test for short messages, not a population estimate.

## Decision criteria set before inference

Require faithful rewrites on all four messages with language, names, times and counts preserved. Require p95 below 10 seconds on initial runs and 6 seconds on repeats, peak RSS under 4 GiB, and zero resident workers when done. Use CPU seconds as an energy proxy. Metal buffer sizes and process RSS cannot measure total unified memory or battery drain.

## Corpus

1. Ana, eu gostaria de saber se você pode enviar os 12 arquivos hoje?
2. João, a gente terminamos o rascunho às 14h.
3. Hi Sam, I just wanted to ask if you could send the 12 files today?
4. Mia, I has finished the draft at 3 PM.

The release RuleEngine with LocalSuggestions fixed both agreement errors and left the other two messages unchanged. Across 100 passes of the four messages, median was 0.833 ms and p95 1.307 ms. OpenCode Go deepseek-v4.1-flash preserved the facts in one batch of four. Its fourth result used “I have finished the draft at 3 PM”, where simple past would be more natural. This was a CLI comparison, not a timed call through the app.

## Reproduction

Use [llama.cpp b13171](https://github.com/ggml-org/llama.cpp/releases/tag/b13171) (MIT) and the Q4_K_M files from [2B](https://huggingface.co/unsloth/Qwen3.5-2B-GGUF/tree/f6d5376be1edb4d416d56da11e5397a961aca8ae) and [4B](https://huggingface.co/unsloth/Qwen3.5-4B-GGUF/tree/e87f176479d0855a907a41277aca2f8ee7a09523) (Apache-2.0 per model cards). Download weights directly from the publisher. Include the runtime license in the app. Local raw results live under work/offline/.

## Results and decision

Run each corpus twice in order with one fresh process per message under sandbox-exec profile (version 1)(allow default)(deny network*). Use the OfflineReview prompt and flags, Portuguese demonstration for Portuguese input. Record wall time, cumulative CPU and maximum resident size from getrusage(RUSAGE_CHILDREN). First pass means first run of each text, not four independent cold boots. Repeats benefit from the file cache. The first 4B pass overlapped other benchmarks. With n=4 the nearest-rank p95 is the maximum.

| Q4_K_M | Download | First pass median / p95 | Repeat median / p95 | Peak RSS | CPU per repeat |
|---|---:|---:|---:|---:|---:|
| 2B | 1,280,835,840 bytes | 0.615 / 0.71 s | 0.615 / 0.66 s | 1.41 GiB | 0.43 s |
| 4B | 2,740,937,888 bytes | 1.74 / 8.51 s | 1.055 / 1.12 s | 2.85 GiB | 0.59 s |

Both preserved facts in 4/4 tuned examples. The 4B used present perfect with a specific past time, so output needs user review. With a separate four-message check without demonstrations the 2B changed “Pedro, eu não vou poder ir à reunião das 9h.” into a question about Pedro attending. The 4B kept the speaker and negation. Select **4B** for an optional Apple Silicon trial. Never auto-apply. Worker exits after each request, leaving no idle inference process. No separate GPU power, battery or low-memory Mac measurements. Logs: approved.txt, held.txt, held4.txt, rules.txt. Retest on lower-memory hardware before general recommendation.

## Integrated QA

The debug bundle was signed ad hoc. Run the bundled executable with `--engine offline --review-once rewrites '<synthetic sentence>'` after installing through Settings. For a process-only network denial prefix that command with `sandbox-exec -p '(version 1)(allow default)(deny network*)'`. Include only synthetic inputs in CLI arguments.

The first integrated call took 7.01 s. The four repeat calls took 1.02, 1.08, 0.98 and 0.98 seconds respectively. Peak process RSS was 3,055,222,784 bytes. Input containing a chat delimiter and a 1,401-byte selection both failed closed. Cancelling during model load stopped inference, a second request on the cancelled client was refused, and rule checking still worked. Worker processes exited. See integration.log and cancel.log.

Desktop tests on a separate QA profile exercised declining and cancelling the download. A loopback-only fixture returned HTTP 503 then served the actual downloaded model. The app retried, checked it, enabled only rewriting, persisted that selection and removed the file on request. The floating panel was inaccessible to the Desktop driver. A native fixture invoked the actual buttons to verify dismissal and confirmation. This does not establish writeback in other apps.
