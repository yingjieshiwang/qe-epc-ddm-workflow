# QE → EPC → DDM：从结构优化到超导配对对称性

[Pb 与 Bi₂Pd 结果图集 / Pb and Bi₂Pd result figures](results/README.md)

[English](README.en.md) · [中文版](README.zh-CN.md) · [从这里开始](docs/00-start-here.md) · [完整流程](docs/03-workflow.md)

这个项目解释并整理一条研究流程：用 **Quantum ESPRESSO（QE）** 计算电子和声子，用 **Wannier90 / WannSymm** 建立保留对称性的电子模型，计算**电子–声子耦合（EPC）**，最后用**直接对角化方法（DDM）** 分解单重态、三重态和不可约表示。

它包含我们已运行流程的加速思路、修正后的便携配对核、保持晶格度量的 joint-WS 插值、小型物理回归测试，以及从 `relax` 到结果解释的新手教程。

**先跑无须 QE 的小例子，再准备真实材料计算。** 本仓库的便携版不是“一条命令自动算完任意材料”的黑盒。真实材料还需要适配 QE/EPW 版本、赝势、原子/自旋轨道顺序、粗网格数据和集群环境。主图表示完整计算流程；便携实现与集群实测模块的边界见[实现状态](docs/12-status-and-provenance.md)。

## 1. 先知道每个词是什么

| 名词 | 它回答的问题 | 主要产物 |
|---|---|---|
| relax / vc-relax | 原子和晶格在什么位置达到平衡？ | 优化结构、力、应力 |
| SCF | 平衡结构中的电子密度是什么？ | 密度、波函数、费米能 |
| NSCF / bands | 指定均匀网格或路径上的电子能量是什么？ | 能带、本征矢 |
| Wannier / WannSymm | 能否用局域轨道快速插值，同时保留实际对称性？ | H(R)、U(k)、对称表示 |
| DFPT / ph.x | 原子小振动如何传播？电子势怎样响应？ | 动力学矩阵、dvscf |
| EPC，矩阵 g | 原子振动如何把一个电子态散射到另一个态？ | 完整复数电声矩阵 |
| joint-WS | 插值时如何一致选择三个位置的周期副本？ | 联合最近像与边界权重 |
| DDM | 哪种配对形状的有效吸引最强？ | 配对强度 λ、本征态 |
| 不可约表示 | 配对态在晶体旋转、镜面、反演下属于哪一类？ | A1g、A1u、Eu 等标签 |

## 2. 十分钟小例子

Python 3.10+。以下在 Linux、macOS 或 Windows 终端运行：

```bash
git clone https://github.com/yingjieshiwang/qe-epc-ddm-workflow.git
cd qe-epc-ddm-workflow
python -m venv .venv
```

激活环境：Linux/macOS 用 `source .venv/bin/activate`，Windows PowerShell 用 `.venv\Scripts\Activate.ps1`。然后：

```bash
python -m pip install -e ".[test]"
python -m pytest -q
qe-ddm demo --output runs/toy --threads 2
```

成功后看 `runs/toy/result.json`。这是可解析的八点自旋小模型，**不是 Pb 或 Bi2Pd 的材料结果**。它演示构核、费米约束、完整简并子空间和 D4h 分解。首次 Numba 编译会额外耗时。

## 3. 完整流程

![QE 到 DDM 流程](assets/workflow.png)

SCF 之后，电子支路和声子支路可以并行。`ph.x` 继承 SCF，不需要等待 Wannier 用的 NSCF。两个支路的结构、物理设置与规范交接必须一致。详细的依赖、文件、执行命令和验收标准见下表。

## 4. 按顺序阅读

| 顺序 | 教程 | 读完后能做什么 |
|---|---|---|
| 0 | [起步与概念](docs/00-start-here.md) | 知道要算什么、什么不能直接推断 |
| 1 | [安装和环境](docs/01-installation.md) | 安装 Python 包；区分本机和 HPC |
| 2 | [配置与文件约定](docs/02-configuration.md) | 规划 k/q 网格、能量零点、单位和路径 |
| 3 | [完整阶段与依赖](docs/03-workflow.md) | 知道各阶段何时能启动、读写什么 |
| 4 | [QE relax / SCF / NSCF](docs/04-qe.md) | 准备保留对称性的电子计算 |
| 5 | [Wannier 窗口、规范、对称化](docs/05-wannier.md) | 避免带数错误和 H/g 规范不一致 |
| 6 | [声子并行与汇总](docs/06-phonons.md) | 按 q×irrep 分任务、正确交接 dvscf |
| 7 | [粗 EPC、joint-WS、细 EPC](docs/07-electron-phonon.md) | 理解三中心插值与实际 g 验证 |
| 8 | [DDM 数学与物理筛选](docs/08-ddm.md) | 避免把 raw 偶宇称三重态当物理解 |
| 9 | [输入格式和结果解释](docs/09-data-contract.md) | 把同规范数据交给便携求解器 |
| 10 | [排错](docs/10-troubleshooting.md) | 根据失败残差定位上游阶段 |
| 11 | [HPC 和自动接续](docs/11-hpc.md) | 改集群路径、提交与恢复阶段 |
| 12 | [实现状态与来源](docs/12-status-and-provenance.md) | 区分本地回归、集群实测和待适配部分 |

## 5. 加速在哪里

- 声子按不同 q 点及不可约表示拆分，资源由集群配置决定。
- 作者派生的粗 EPC 使用原生 direct-q、复用不可变波函数缓存，保留完整复数和所有组间散射。
- 细 EPC 使用 joint-WS 的正确边界权重和 FFT，按原子/轨道块控制内存。
- DDM 使用 Numba 并行构核、原矩阵缓存和 Arnoldi；单态使用 scalar identity 投影。
- 检查点绑定输入与源码哈希；失败时保留证据，不重新读取已经提交且匹配的数据。

加速不等于修改物理：本仓库保留独立 NumPy 参考核、解析插值模型和费米约束测试。

## 6. 当前适用范围和基准

物理分解面向**非磁、SOC、同时保有空间反演 P 与时间反演 T 的模型**。便携特征标支持 D4h、Oh；真实材料的 sewing 必须由实际波函数构建，不能使用 toy 的自旋表示代替。

Pb 作者参数对照得到主导 A1g≈1.6770、A1u≈0.7340。它们接近论文图中的约 1.72、0.75，但 T1u/T2u 对应差异尚未解决。该 Pb 参考的独立路径拟合及小虚频限制也原样保留。**不能称为全部表示与作者完全一致或材料网格已收敛。**

配对核 λ 无量纲，不能直接当作 Tc。通过对称性也不代表电子/声子网格、展宽和频率截止已经收敛。

## 7. 软件来源

原作者：[ZimengZeng-THU/Resolving-different-superconducting-pairing](https://github.com/ZimengZeng-THU/Resolving-different-superconducting-pairing)，参考提交 `5180efe99786516cfef018f65b2b6c3ac0419561`；论文 DOI：[10.1103/PhysRevB.111.094523](https://doi.org/10.1103/PhysRevB.111.094523)。

本仓库保留上游归属；未附许可证的作者 Python 文件不直接打包重分发。便携数学实现、驱动、教程和回归测试见 `src/`、`tests/`、`docs/`。QE/EPW 补丁的基线、来源与构建限制见 [patches/README.md](patches/README.md)。

许可：[GPL-2.0-or-later](LICENSE)；第三方声明：[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
