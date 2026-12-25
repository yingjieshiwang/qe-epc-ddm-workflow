# 02 配置、网格和单位 / Configuration

## 四种网格分开记录

| 网格 | 负责什么 | 是否必须相同 |
|---|---|---|
| SCF k | 密度和金属积分 | 与其他网格不机械要求相同 |
| NSCF / 粗 EPC k | Wannier 和粗 g 的电子态 | 必须与粗 EPC 读入、U(k) 匹配 |
| DFPT 粗 q | 动力学矩阵和势导数 | 必须完整、有规则网格和 q 星映射 |
| 细 k / 细 q | 费米面与配对核积分 | 检查 k→k+q 和对称性闭合 |

例如 24×24×16 的 SCF 与 4×4×4 的 q 是一种选取，不是普适最优。不能从目录名猜实际网格；读输入、QE XML 和输出。偏移也属于网格身份。`(0,0,0)` 与 `(0.5,0.5,0)` 不能混用。

## 一份配置要包含什么

见 `examples/material-config.json`。配置中的 `tools` 是执行程序，`commands` 是你已适配的阶段命令。`qe-ddm plan` 不提交任务。`qe-ddm run --stage ...` 只执行明确配置的一阶段，不会自动代你生成所有材料适配器。

每阶段声明输入和输出文件；质量检查额外声明 `gate` JSON。下游只接受上游完成且文件哈希仍匹配。重新计算归档旧 `.workflow/` 记录与阶段日志，不覆盖失败证据。

## 单位约定

- QE 常见能量是 Ry；XML 本征值有其 schema 单位，必须读取实际定义。
- 图通常使用 eV，转换常数固定为 `1 Ry = 13.605693122994 eV`。
- 声子频率需区分 Ry、meV、cm⁻¹；保留有符号频率。
- 原生 Cartesian g、质量加权导数、零点归一化 g 和 DDM 输入不是同一种数组。
- `G_author_input` 已经包含生产适配器约定的频率因子；不得再除一次频率。
- DDM 的积分权重和归一化 DOS 分开记录。MP1 DOS 非正时不能采用该绝对 λ。

**English summary.** Track SCF k, coarse electronic k, DFPT q, and fine k/q separately, including offsets and actual metadata. Units and frequency normalization are part of the data contract. The JSON planner is explicit and does not invent material-specific commands.
