# Onbox 2 · Local LLMs on macOS

Onbox 2 is a native macOS app for running language models on Apple Silicon. It helps users decide how much context fits in memory, compare inference settings and connect local clients to a saved model configuration.

**Swift · SwiftUI · AppKit · GGUF · HTTP/SSE · Swift Testing**

This repository contains two development screenshots and a standalone Swift package extracted from the app. The complete app, inference engines and model weights are outside this sample.

## What happens when a 127,036-token prompt runs on a 24 GiB Mac?

**306 seconds to the first token on a cold run. 81 milliseconds on an identical repeat.** The second request reused 127,032 tokens from cache. Only four tokens needed processing. Reporting the warm result alone would misrepresent the cost of a new document.

I used AI coding tools to develop Onbox 2. My work focused on defining model configurations, choosing what to measure and checking generated changes against real inference runs and automated tests.

### Benchmark evidence

OnboxCheck on an M4 Pro with 24 GiB of unified memory, Qwen4 GSQ-RCO, engine build `b13171-mix-b01aa90`, 131,072-token context and Q8_0 KV cache. Both paths use the same Swift client. The direct path bypasses the Onbox coordinator.

| Input / output tokens | State | Direct tok/s | Coordinator tok/s | Coordinator time to first token |
|---|---|---:|---:|---:|
| 41 / 161 | Cold | 55.30 | 55.21 | 311.82 ms |
| 41 / 161 | Warm | 55.63 | 55.09 | 53.63 ms |
| 127,036 / 18 | Cold | 42.33 | 42.37 | 306.02 s |
| 127,036 / 18 | Warm | 42.74 | 42.77 | 81.02 ms |

Each cell is the median of three trials. Time to first token starts when the engine is ready and can include reasoning. Generation speed excludes prompt processing. The long input used repetitive filler and a short retrieval task. This measures runtime behavior on one machine. It does not establish long-document comprehension or a statistically significant difference between paths.

Recalculate the table from [24 exported measurements](benchmarks/trials.csv) with Python 3. Empty cache fields mean the counters were unavailable. The script analyzes recorded data without running a model.

```sh
python3 benchmarks/summarize.py
```

## How much context can I afford?

The library estimates Metal memory use before loading a model. In this example, switching from 128K to 64K reduces the estimate by 1,033 MiB. The interface leaves the measured peak blank until a comparable run is available.

![Onbox library comparing estimated Metal allocations for five context lengths](images/context.png)

## Can I compare these runs?

The screenshots are from development sessions separate from the table above. The benchmark view separates cold starts from warm runs and reports generation speed, time to first token, memory and swap. In the example below, the two runs followed different protocols. Onbox shows the measurements and suppresses percentage changes that could mislead the reader.

![Benchmark history showing a protocol mismatch between two runs](images/benchmark.png)

## Code walkthrough · Detecting sustained slowdowns

A short dip in tokens per second can make a warning distracting. Onbox checks whether a drop persists while macOS reports elevated memory pressure.

1. [MacResources.swift](Sources/OnboxCore/MacResources.swift) reads memory pressure, swap and VM statistics using Darwin APIs. Sampling frequency depends on window visibility and inference activity.
2. [PressureTrend.swift](Sources/OnboxCore/PressureTrend.swift) uses the median of the first five valid rates as a baseline. The indicator requires at least 60 seconds at the warning level and at least 10 seconds at or below 80% of baseline. A gap longer than five seconds resets the history.
3. [PressureTrendTests.swift](Tests/OnboxCoreTests/PressureTrendTests.swift) covers brief dips, sustained pressure and missing measurements using simulated time.

The indicator reports concurrent observations. It cannot establish the cause of a slowdown. The detector stores only timing and rate data for the current generation.

### Run the sample

On macOS 26 or later with Swift 6.2 or later, run the following from the repository root.

```sh
swift test
```

The three tests require no model downloads, API keys or running inference service.

## Local client integration in the full app

The app exposes model discovery and chat completions on IPv4 loopback. Each authorized client gets a revocable session key tied to a saved model revision. Responses can stream over Server-Sent Events. Revocation blocks new requests while an in-flight response may finish.
