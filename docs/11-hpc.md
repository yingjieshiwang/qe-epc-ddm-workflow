# 11 HPC、自动接续与恢复 / HPC execution

## 从本机到集群

Python demo 在本机运行。QE、MPI 与大规模 g 一般在 Linux/HPC 运行。先复制小配置与源码，安装兼容环境，再做一节点真实小例，不要把 Windows 的环境直接当 Linux 二进制环境。

例子：`examples/lsf/ph_irrep.lsf`。先修改 `#BSUB -q`、核数、内存、墙钟、绝对工作路径和模块设置。不要照搬别人的队列名或认为某个节点固定可用。

```bash
export QE_BIN=/path/to/qe/bin
bsub < examples/lsf/ph_irrep.lsf
```

## 阶段驱动

```bash
qe-ddm plan examples/material-config.json
qe-ddm run examples/material-config.json --stage relax
qe-ddm run examples/material-config.json --stage scf
```

示例配置只定义已展示的 QE 命令。其余材料适配器不自动填入；未配置会明确拒绝。`plan` 不执行，`run` 不生成全网格海量作业。

阶段设置 `argv`、`cwd`、`inputs`、`outputs`，检查阶段另设 `gate`。成功不仅要求进程返回 0，还要求输出存在、哈希可读；检查阶段的 JSON 必须 `status=PASSED`。集群适配器应记录每个 MPI rank 的退出状态。

q×irrep 批量提交前从真实 PH patterns 建立清单，分配任务ID和独立 scratch；合并/细插值/DDM 依赖真正的上游完成状态。可以用 LSF `done(jobid)` 做作业依赖，但实际数据依赖仍需科学验收。

## 内存和线程

便携核使用 complex128，full 矩阵约 `16 × (4N)²` 字节，另有 g、投影矩阵和本征求解内存，N 很大时不适合笔记本。当前 portable v0.1 的 `solve` 将矩阵放内存，输出保存并不等于完整 streaming 接续。生产大数据版本另用分块/缓存适配器。

避免同时启用 MPI × OpenMP × BLAS 全核导致过订阅。分阶段实测，选相应线程；不要把一组材料的最佳“20 MPI/8q”复制为所有体系的标准。

## 恢复

文件先写临时名，flush/fsync 后改名，清单是提交标记。复用前检查源stat、源码与模型哈希、形状和内容。归档失败状态后新建 attempt，更新依赖到新jobid，防止旧 failure 让新任务马上退出。

**English summary.** Configure your own scheduler and immutable input cache. The portable runner executes one explicitly configured stage and validates declared artifacts; it is not a universal scheduler. Large production kernels need bounded-memory adapters beyond the in-memory v0.1 demonstration solver.
