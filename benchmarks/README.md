# What the measurements show

[Back to Onbox](../README.md) · [CSV](trials.csv) · [Python analysis](summarize.py)

## Inference on a 24 GiB M4 Pro

The experiment asks how much generation speed changes when the same Swift client calls the engine directly or through the app coordinator. The model was Qwen4 GSQ-RCO, build `b13171-mix-b01aa90`, configured for 131,072 tokens and Q8_0 KV cache. Each scenario has three cold/warm pairs per path. The table shows medians across the 36 recorded trials, three observations per cell.

| Input / output tokens | State | Direct tok/s | Coordinator tok/s | Direct first token | Coordinator first token |
|---|---|---:|---:|---:|---:|
| 41 / 161 | Cold | 55.30 | 55.21 | 307.16 ms | 311.82 ms |
| 41 / 161 | Warm | 55.63 | 55.09 | 55.02 ms | 53.63 ms |
| 6,551 / 53 | Cold | 50.83 | 51.41 | 17.40 s | 17.38 s |
| 6,551 / 53 | Warm | 51.36 | 51.76 | 52.52 ms | 52.88 ms |
| 127,036 / 18 | Cold | 42.33 | 42.37 | 306.04 s | 306.02 s |
| 127,036 / 18 | Warm | 42.74 | 42.77 | 85.52 ms | 81.02 ms |

- **Cold** starts a new process. First-token timing begins when the engine is ready and includes any reasoning. Loading is recorded separately. Generation rate excludes prompt processing.
- **Warm** repeats the same input with the engine resident. For the long prompt, 127,032 tokens came from cache and four were evaluated. This synthetic retrieval task used repetitive filler and a short answer. It tells us little about understanding a long document.
- **Code** used a Swift question with a short expected answer. The first direct load took 18.82 seconds. The other five loads took 1.91–2.31 seconds. The CSV retains the outlier.
- **Reading the CSV.** The path called `swift` uses the coordinator. Blank fields mean a counter was absent. `macPeakBytes` measures the whole Mac. The script recalculates recorded results. The engine and original runner are outside this repository.

The largest absolute difference in median generation rate between paths was about 1.15%. With three observations per condition, these runs cannot establish a speed advantage.

## Additional checks on development builds

These are separate checks with different setups. They are excluded from the inference table.

| Question | Test | Observation |
|---|---|---|
| Can an engine update break a preset? | Compare two releases with a saved configuration before switching. | The [comparison view](../images/upgrade.png) displays throughput and resource changes alongside compatibility checks. |
| What happens if a client disconnects? | Interrupt a local test tunnel. | The [diagnostics](../images/disconnect.png) identify the failed stage and mark downstream checks as unverified. |
| Can a second client interrupt generation? | Submit two requests through isolated SSH test connections. | The second request received HTTP 429 and the first completed. |
| Does closing the window stop detailed sampling? | Reopen the window 20 times in an isolated installation, with no loaded engine. | All 40 detail samples occurred with the panel open. Process memory fluctuated between about 35 and 48 MiB. Longer sessions remain untested by this experiment. |
| How costly are two idle connections? | Three 65-second intervals per view with two simulated SSH peers and no loaded model. | Median app CPU was 0.503% of one core in overview and 0.115% in menu-only mode. This excludes the SSH processes. |
| Can a damaged library be restored accidentally? | Attempt migration with three damaged test archives and a valid copy. | All three damaged archives were rejected. The valid copy recovered the saved 131,072-token preset. |
| Can a download resume? | Resume a partial import in an isolated preview. | The transfer resumed. A separate multipart selection test timed out twice on the packaged preview, so packaged multipart import remains unverified in that series. |

The local API binds to IPv4 loopback and uses per-client session keys. Revoking a key blocks new requests while an in-flight response may finish. The SSH integration was also checked with synthetic requests from VMs. The timing table measures the local test client only.
