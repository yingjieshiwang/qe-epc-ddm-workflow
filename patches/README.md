# QE / EPW 修改与构建边界 / Patches and build scope

`production_sources/` 是从实际部署构建取回的相关 Fortran 源。`source_manifest.json` 的 SHA256 对应取回字节，不包含账号或服务器登录信息。QE/EPW 派生文件按上游 GPL 许可保留归属。

## QE/D3

QE 7.0 基线：`bcbb9787c58f17a467653707917172ffc4053dd9`。部署版 `ddm-d3-phasefixed-20261127` 使用官方 D3 力的相容超胞有限差分组装力常数，遵循保存的三体设置；各 PH image 内的 MPI rank 共同参与 D3 内部归约。相位接口按 QE 正 Fourier 约定处理，不能再共轭一次。

`qe7-d3-actual.patch` 与上述固定上游提交的源文件比较生成，包含已有文件修改与两个新增 Fortran 源；它不是预编译安装包。`baseline.json` 记录公开上游地址，`production_sources` 保留实际版本供对照。若 patch 无法干净应用，应先核对基线而不是强行模糊合并。

构建方向：在独立 QE 源树配置 MPI、BLAS/FFT，应用已核对补丁和新增源，重新生成依赖并编译 pw/ph/q2r/matdyn。随后做无D3零差值、D3符号/相位、小超胞独立差分和MPI一致性测试。旧机器的预编译文件不作为便携发布内容。

## EPW

`epw-presym.patch` 将实际晶体/TR 对称性的恢复放到 q 表生成之前，防止完整NSCF的 nosym/noinv 元数据改变 PH 的 q 星库存。生产构建基于 `epw-direct-q-validation-20261224`，其中已有 direct-q、Cartesian 复数导出和缓存修改。

**这个 presym 补丁不能单独把 stock EPW 变成完整 direct-q 导出器。** 本仓库的几个实际源快照与 `tools/native_parts.py` 说明接口与读取格式，但尚未提供全部上游派生构建的可移植重建包。实际部署二进制不随仓库分发；请先按数据契约提供完整粗 g 或适配你的 EPW 导出。

## Portable Python

`src/qe_ddm/core.py` 是显式数学公式和投影的便携重构，保留生产修正的 scalar identity 定义，使用 complex128。它不直接复制无许可证的作者类。小例回归通过后仍需在同一实际输入上对照生产结果，再用于材料结论。

**English summary.** Sources and patches retain exact provenance and explicit limits. The QE patch needs its two added source files and build-system integration. The EPW presym patch applies to an already modified native direct-q build and is not a complete stock-EPW exporter. No unverified portable end-to-end build claim is made.
