# 03 从 relax 到结果的阶段表 / Full workflow

```mermaid
flowchart TD
  R[relax / vc-relax] --> S[最终 SCF]
  S --> N[完整粗 k NSCF]
  S --> B[独立 DFT 能带]
  N --> W[Wannier + 窗口计数]
  W --> Y[原子规范 + WannSymm]
  Y --> E{电子拟合与对称性}
  B --> E
  S --> P[PH 初始化一次]
  P --> Q[q × irrep 并行 DFPT]
  Q --> M[完整 dyn / dvscf / phsave / IFC]
  M --> H{声子质量}
  E --> C[原生粗 EPC + 同一 U 双端变换]
  H --> C
  C --> G{实际粗 g 检查}
  G --> J[joint-WS 极简验证 + FFT细插值]
  J --> F{实际细 g 全态对检查}
  F --> D[同规范、费米物理域、加速 DDM]
  D --> X{逐分量物理检查}
  X --> I[完整简并子空间与不可约表示]
```

| 阶段 | 输入 | 输出 | 通过条件 |
|---|---|---|---|
| relax | 结构、赝势、泛函、SOC/D3 | 最终结构 | 力/应力收敛、空间群符合约束 |
| scf | 最终结构 | `.save`、密度、波函数 | 电子收敛、文件可读、参数记录 |
| bands | SCF 密度、独立路径 | DFT 曲线 | 能量零点和坐标明确 |
| nscf | SCF 密度、完整均匀 k | 本征态与波函数 | k 覆盖、带数、格式符合接口 |
| wannier | NSCF + amn/mmn/eig | H(R)、U(k) | 窗口数目、收敛与独立路径拟合 |
| wannsymm | 完整子空间、原子表示 | 对称 H、完整 U、sewing | H 协变与子空间闭合 |
| ph_init | SCF | patterns、q/irrep 库 | 3Nat 模式和表示盘点 |
| ph_irreps | 每任务独立 scratch | 各表示响应 | 所有要求表示收敛完成 |
| ph_merge | 全表示输出 | dyn、dvscf、phsave、IFC | 完整覆盖、无重复、字节/模式一致 |
| coarse_epc | 同结构电子、PH 响应、U | 完整复 Cartesian g | 原生格式、所有组间散射 |
| coarse_g_check | 粗 g 与实际 sewings | 残差报告 | 空间、TR、正反散射 |
| fine_pilot | 小实际块、解析模型 | 直接/FFT 对照 | 权重、相位、度量和协变通过 |
| fine_epc | 粗 g 系数与模型 | 细 g、本征帧与映射 | 块清单、哈希、单位完整 |
| fine_g_check | 实际全部保留态对 | 全量检查报告 | 空间/TR/互易性通过 |
| ddm | 同规范输入、权重 | 原核、物理域谱、gap | 原方程残差和完整简并簇 |
| physical_check | gap、帧、k→−k | 每分量检查 | Cooper 反对称、宇称、自旋约定 |
| irreps | 完整简并簇、群操作 | 表示、λ、简并度 | 全群闭合、特征标整性 |

“任务 RUN”不等于正在算其主阶段：细插值进程可能在等上游系数。以阶段状态和实际计数判断。

**English summary.** The dependency graph is a DAG, not a single serial chain. DFPT and the electronic branch start from SCF independently. Every handoff declares a data contract and quality gate; a launcher exit code or job state is insufficient.
