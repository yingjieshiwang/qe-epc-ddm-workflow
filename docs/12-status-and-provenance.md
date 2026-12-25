# 12 实现状态与来源 / Status and provenance

## 可运行与待适配的边界

| 内容 | 此仓库状态 |
|---|---|
| Numba corrected scalar/full/triplet kernel | 便携可运行；独立 NumPy/Pauli 回归 |
| even-singlet / odd-triplet 物理域 | 便携可运行；要求输入已经规范化 |
| 原方程、轨道 Fermi、宇称 | `solve` 对主导完整本征簇执行 |
| SVD / D4h / Oh 特征标 | 便携函数；toy 有实际小例，真实材料需实际 sewing |
| metric joint-WS 直接/FFT | 便携块实现；解析与 fcc 边界测试 |
| QE relax→SCF→NSCF→PH | 教程、输入骨架、明确阶段计划 |
| D3 和 EPW 初始化修改 | 实际部署源快照、补丁与来源清单 |
| 大规模 direct-q / 分批缓存 | 集群实测思路与数据读取工具；完整构建依赖特定上游派生源码 |
| 任意材料一键自动整链 | 尚未提供；不自动生成所有适配器 |
| 便携内核与生产旧 float32 全数据等价 | 小核公式回归有证据；本便携重构尚未重算完整材料 |

## 固定版本

- QE 基线：QE 7.0，历史记录 commit `bcbb9787c58f17a467653707917172ffc4053dd9`。
- D3 部署修正版：`ddm-d3-phasefixed-20261127`，显式正 Fourier 相位接口处理。
- 原生粗 EPC：`epw-direct-q-presym-20261225`，基于 `epw-direct-q-validation-20261224` 算法。
- 生产修正加速 DDM：`ddm-corrected-fast-v2-20261224`。
- 作者 Python 参考 commit：`5180efe99786516cfef018f65b2b6c3ac0419561`。

名字中的日期是版本标识，不自动代表此仓库内每个重构文件在那天执行。`patches/source_manifest.json` 记录取回的实际部署源哈希。

## Pb 对照应该怎样读

| 表示 | 论文图5的舍入 λ | 原生产参考 λ |
|---|---:|---:|
| A1g | 1.72 | 1.677013 |
| A1u | 0.75 | 0.734022 |
| T2u | 0.47 | 0.182440 |
| T2g | 0.20 | 0.1958 |
| Eu | 0.18 | 0.1875 |
| Eg | 0.17 | 0.1779 |

原生产计算约0.458966的奇三维空间独立分解为 T1u，不能为了接近0.47将其改名 T2u。差异原因仍未确定。主导通道接近并不等于所有表示都复现。

该作者参数模型独立电子路径误差约112 meV，原20 meV门槛失败；细声子近Γ小虚频约−2.93 cm⁻¹，原稳定性门槛失败。另保留作者既有5 cm⁻¹截止的限定参考分支，不能称为严格稳定材料预测。实际细 Cartesian g 的全部48操作、TR和互易性检查通过，约4.23×10⁻¹⁵。

## 结果使用

引用作者方法与所用软件。报告 SCF/NSCF/q/fine 网格、offset、展宽、窗口、规范、频率截止、DOS归一化及失败门槛。便携包重新跑出的教学结果不得与原生产材料数值混为一谈。

**English summary.** This repository distinguishes a tested portable numerical core, documented production recipes and remaining material-specific integration. The Pb reference has unresolved irrep correspondence, an electronic interpolation limit and soft phonons. Preserve those limits rather than presenting partial agreement as a complete reproduction.
