# Onbox · Local LLMs on Apple Silicon

**How much context can I use on a Mac with 24 GiB of unified memory?** I built Onbox to answer that question before connecting a local model to a coding agent. It is a modular macOS app for configuring inference engines, comparing presets and serving models to other tools.

[Interface gallery](GALLERY.md) · [36 measurements and methodology](benchmarks/README.md) · [Swift sample](Sources/OnboxCore) · [Tests](Tests/OnboxCoreTests)

![Dashboard during local generation with two test clients](images/overview.png)

*This portfolio includes selected source, test data and development screenshots. The full application, installers and model weights remain private.*

## Why I built it

LM Studio and Ollama inspired the workflow. I wanted to change engine versions without rebuilding my setup, see how much memory a longer context might need, and decide which configuration to expose to each client. The design separates **engine versions**, **model files**, **saved settings** and **client access**.

I define the requirements, choose the models and run comparisons on my own hardware. I use Codex and Claude Code to implement changes, then check the behavior against test cases and compare outputs. My main focus is local inference and integration.

## From model selection to an agent

1. **Choose a model.** I check the model card and inspect the files. A download size alone cannot tell me how much memory will be available for the KV cache and temporary buffers.
2. **Configure a preset.** I adjust context length, cache precision and generation settings. I mainly test GGUF with llama.cpp and Unsloth Metal. The app also supports MLX through oMLX. My MLX testing is limited, so I draw no general performance comparison between engines.
3. **Measure.** I compare cold and warm runs, time to first token, generation speed, system memory and swap. The app keeps incompatible benchmark protocols separate.
4. **Connect.** Local clients can discover models and request streaming responses over HTTP. I also connect OpenCode and DeepSeek Harness running in Proxmox VMs through SSH tunnels.

![Estimating Metal allocations before switching context length](images/context.png)

With this preset, choosing 64K instead of 128K lowers the estimated Metal allocation by 1,033 MiB. The empty peak column matters. The estimate excludes other processes and is separate from measured system memory.

## A benchmark that changed how I report latency

On an M4 Pro, the median time to the first token for a 127,036-token input was **306.02 seconds cold** and **81.02 milliseconds on an identical repeat** through the coordinator. The warm run reused 127,032 tokens. Only four needed processing. The cold measurement is more useful when estimating the cost of a new document.

[Inspect the trials](benchmarks/trials.csv) or recompute the medians with Python 3, without downloading a model.

```sh
python3 benchmarks/summarize.py
```

![Benchmark history warning about different protocols](images/benchmark.png)

## Run a small part of Onbox

The Swift package isolates the slowdown indicator. [MacResources](Sources/OnboxCore/MacResources.swift) reads macOS memory statistics. [PressureTrend](Sources/OnboxCore/PressureTrend.swift) uses the median of the first five valid generation rates as a baseline. The indicator requires 60 seconds of elevated pressure and 10 seconds at or below 80% of baseline. A sampling gap over five seconds clears the history. The signal describes a correlation and cannot establish causation.

On macOS 26 with Swift 6.2 or newer, run the [three tests](Tests/OnboxCoreTests/PressureTrendTests.swift) with simulated time.

```sh
swift test
```

The tests cover transient dips, sustained slowdowns and missing measurements. They need no model, credentials or running service.
