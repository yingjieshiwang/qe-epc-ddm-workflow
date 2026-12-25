# 07 粗电声、joint-WS、细电声 / EPC and interpolation

## 粗 EPC 保存什么

完整复数 Cartesian 导数 `g(k,q)`，以及两端电子态、q、原子位移方向、单位和规范映射。不能只保留 `|g|²`：DDM 与 TR/空间变换需要复数相位和组间矩阵信息。

原生 direct-q 的加速方式是把不同 q 分发给独立任务、重用不可变电子缓存，而不是删掉组间散射。生成 q 星表之前须恢复物理晶体/TR 对称性。初始化补丁与该导出格式属于特定上游派生构建，见 `patches/README.md`。

## joint-WS 是什么

WS = Wigner–Seitz。电声矩阵连接两个电子 Wannier 轨道和一个被位移的原子，是三中心对象。周期像的选择需联合处理：先找电子键的最近周期像，再以电子键中心为参照选择扰动原子的最近像，等距边界全部保留并归一权重。

这不是新增的相互作用。它决定从有限粗网格向连续 k/q 插值时采用哪些等价实空间副本。对非正交晶胞，距离必须按真实晶格度量 `|r · cell|²` 计算，不能逐坐标独立判断。

`src/qe_ddm/joint_ws.py` 提供联合支持、直接 Fourier 和块 FFT。最近像搜索半径需在材料上扩大一圈独立验证；小例测试覆盖 fcc 的已知支持，不构成任意扭曲晶胞的全局证明。

## 扩大细网格之前

1. 解析键模型：直接 Fourier 与 FFT 一致。
2. 实际粗点复现、边界相位和偏移网格检查。
3. 离粗点 pilot：空间/TR/正反散射协变。
4. 再提交细 q 分块；分块大小先做计时和内存试算，不把某次“8q最快”当普适常数。

粗 g 的任何有限对称修正都需报告修正前残差与相对改变量。不能靠任意平均最终细 g 来掩盖映射/规范错误。

## 细 g 验收

检查全部保留费米态对的实际复矩阵，不用 H 对称性代替。核对空间协变、TR、`k,q` 与 `k+q,-q` 的正反散射、模式归一化、q 索引和单位。用 Cartesian g 能避开声子简并本征矢任意旋转；进入模式基时必须同步变换。

**English summary.** Joint-WS is a joint periodic-image construction for two electronic centers and one displacement center. It preserves boundary weights and the actual lattice metric. Validate analytic and actual off-coarse pilots before large FFT jobs, then audit actual fine complex vertices rather than only the Hamiltonian.
