# 06 声子并行与汇总 / Parallel phonons

## 初始化一次

`ph.x` 使用 SCF 的密度与波函数。先在规则粗 q 网格生成 patterns 与 q 星库存，盘点每个不可约 q 的表示数与扰动模式范围，确保合计 3Nat 模式。初始化示例见 `examples/qe/bi2pd/ph_init.in`。

```bash
mpirun -np 40 "$QE_BIN/ph.x" -in ph_init.in > ph_init.out
```

## q × irrep 独立任务

每个任务设置对应的 `start_q=last_q`、`start_irr=last_irr`。任务使用独立可写 scratch，输入的 SCF 数据与 patterns 必须相同。示例 `ph_q_irrep.in` 中的 q/irrep 只是占位示范，必须由实际 inventory 生成。

不要让多个任务同时写同一个 `_ph0`。共享大波函数可以设计不可变只读缓存，但密度 XML、恢复状态及响应输出必须隔离。每任务单节点只是资源配置，若内存不足应先小例测量。

## 汇总不能只拼一个 dyn 文件

电声还需要完整的势导数与 `phsave`。按全局扰动编号合并 `dvscf` 的二进制记录，核对无缺失、无重复、模式大小、完成标记与字节范围哈希。`tools/ph_merge.py` 是已有汇总的便携辅助函数；它要求调用者提供正确全局模式范围，不会从文件名猜。

在完整 q 网格下生成 IFC 并检查声学和规则、空间群及声子稳定性。单个离网格补算点作为插值验证，不能偷偷添加为多一个规则 q 网格点。

## D3 / 无 D3 比较

固定同一几何时，标准 D3 的能量/力项不直接作为电子 Kohn–Sham 势进入固定几何 SCF；主要区别通常来自平衡结构与 IFC。但实现、几何、赝势和响应交接仍需明确。若比较完全独立平衡模型，应分别优化并重算对应电子/声子。若只比较同结构的 IFC 修正，要明确标成受控比较，保留代码版本及符号测试。

**English summary.** Initialize the PH inventory once, run independent q/irrep jobs with isolated writable scratch, and merge global perturbation records with coverage and byte checks. Keep dyn, dvscf and phsave. An off-grid diagnostic point is not another member of the regular q mesh.
