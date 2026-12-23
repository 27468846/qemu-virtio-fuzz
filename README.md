# qemu-virtio-fuzz

在 GitHub Actions 上编译 **qemu 6.2.0 自带的 libFuzzer**（`qemu-fuzz-x86_64`，带 ASan+UBSan），把 virtio 设备模型拉起来分片 fuzz。

不是我自己写的模型，是真实 `hw/virtio/*` 与 `hw/9pfs`、`hw/block`、`hw/scsi`、`hw/display` 代码路径，是真二进制。

## 跑什么

| target | 覆盖的设备面 |
|---|---|
| `generic-fuzz-virtio-9p-synth` | virtio-9p 的合成后端，FUSE 请求解析入口 |
| `generic-fuzz-virtio-blk` | virtio-blk 描述符链、请求头解析 |
| `generic-fuzz-virtio-scsi` | virtio-scsi 命令队列 |
| `generic-fuzz-virtio-gpu` | virtio-gpu 命令流（资源创建/绑定/传输） |
| `generic-fuzz-virtio-balloon` | virtio-balloon |
| `generic-fuzz-virtio-rng` | virtio-rng |

`9p` 目标必须 `--enable-virtfs` 才会有，configure 里已带。

## 两个必踩的坑（已在 workflow 里处理）

1. **`CXX=clang++` 必须显式给**。只给 `CC=clang` 时链接阶段用 g++，直接报
   `unrecognized argument to '-fsanitize=': 'fuzzer'`。
2. **用官方发布包，不要 Debian dfsg 包**。dfsg 剥掉了非自由固件，`pc-bios/` 缺文件会导致运行期报错，需要手造几十个空占位——官方 `qemu-6.2.0.tar.xz` 自带 178 个 `pc-bios` 条目，直接可用。

## 怎么跑

网页：**Actions → qemu-virtio-fuzz → Run workflow**，可填 `fuzz_seconds`（默认 3000）与 `shards`。

默认矩阵：6 目标 × 6 分片 = **36 个并行 job**，每片 `-seed` 错开、语料走 `actions/cache` 跨 run 累积，crash 落 `artifacts/` 按 artifact 回传，`stat::` 写进 job summary。

本地等价跑法（单机并行，不分片）：

```bash
bash tools/run-local.sh /path/to/qemu/build/qemu-fuzz-x86_64 600
```

## 算力参考（实测，非估算）

本地 2 核沙盒上 `virtio-9p-synth` 实测 **52 exec/s**（6000 runs / 115 s），新增 153 个覆盖单元，峰值 RSS 89 MB。CI 侧按 GitHub 2 核 runner 保守折算：

| 配置 | 聚合吞吐 | 1 小时累计执行 |
|---|---|---|
| 本地 2 核 | ~100 /s | ~36 万 |
| CI 36 job | ~3700 /s | 约 1300 万 |

## 边界（别把这里的东西当 CVE）

- 本地与 CI 跑到现在 **零崩溃**，所以本仓库**不声称任何 CVE**。
- OSS-Fuzz 上 qemu 的历史发现量级是「机器年」，几小时的分片跑完没有结果属正常。
- 本仓库的价值是把「能不能跑」变成「能跑多少」：一条可复现、可扩展、crash 可回传的管道。
