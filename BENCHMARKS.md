# Benchmarks — cartone

Measured 2026-11-27 (batch B1) on primo: 13th Gen Intel Core i7-13620H,
16 threads, 62 GiB RAM, cargo/rustc 1.100.0. The bench harness
(`benches/hot_paths.rs`, hand-rolled on `std::time`, `harness = false`)
drives the **debug** server binary over stdio; numbers are single-run
and primo is a shared machine, so treat them as orientation, not
lab-grade. Reproduce with:

```sh
cargo build --examples --benches
cargo bench --bench hot_paths
cargo run --example stdio_session   # the session the bench drives
```

## Workloads

| Workload | Definition |
| --- | --- |
| `cold_start_discover` | Spawn the server, send `server/discover` (modern era 2026-07-28), await the response; averaged over 5 spawns. |
| `tools_list` | `tools/list` on a warm session; 20 warmup calls, then 200 measured calls. |
| `tool_call` | Representative read-only call `list_routes` on a warm session; 20 warmup calls, then 200 measured calls. |

Session setup: `CARTONE_DATA_DIR` points at a fresh temp dir; the server writes and uses its built-in default route table.

Tool surface seen by the example: 6 tools (submit_job, get_job, list_jobs, cancel_job, list_routes, ledger_summary).

## Results (2026-11-27 run)

| Workload | Result |
| --- | --- |
| cold start → discover | 73.36 ms per spawn (avg of 5) |
| tools/list | 7,297,255 ns/op (137.0 ops/s) |
| tools/call `list_routes` | 3,545,748 ns/op (282.0 ops/s) |

## Gates at the same commit

- `cargo build --examples` — clean
- `cargo run --example stdio_session` — green (`stdio_session: ok`)
- `cargo bench --bench hot_paths` — runs to the numbers above
- `cargo test` — 31 passed, 0 failed
- `cargo clippy --examples --benches` — no errors or warnings on the added files

Base commit: `ce8e70d` (main). Branch: `pax/benchmarks-examples-20261127`.
