# Pb（铅）结果图 / Pb result figures

[返回图集 / Gallery](../README.md)

本组为作者参数参考分支：fcc 单原子原胞、SOC、PZ-LDA、不加 D3；SCF 为 10³ 偏移网格，Wannier 与粗 q 网格为 6³，细电子/声子网格为 20³，8 个 spinor Wannier 轨道。结果用于固定作者参数模型的软件与对称性对照。

Author-parameter reference: fcc Pb, SOC, PZ-LDA, no D3; shifted 10³ SCF, 6³ Wannier/coarse q grids, 20³ fine grids and eight spinor Wannier orbitals.

## 电子能带与 Wannier / Electronic bands and Wannier

![Pb DFT and Wannier](01_bands_and_wannier/electron_Wannier_comparison.png)

该图同时展示 DFT 与 Wannier 能带。独立路径最大误差约 112 meV，未通过保留的 20 meV 门槛，不能称为已收敛的 Pb 材料预测。

The independent-path maximum error is about 112 meV; the original 20 meV fit criterion is not met. This is not a converged material prediction.

## 声子 / Phonons

![Pb phonons](02_phonons/phonon_dispersion.png)

20³ 全网格近 Γ 仍有最低约 −2.93 cm⁻¹ 的小虚频，原生 QE matdyn 复现。原声子稳定性门槛没有通过。DDM 参考分支使用作者上游既有的 5 cm⁻¹ 截止，未把负频率取绝对值或裁零。

The full 20³ grid retains soft modes near Γ down to about −2.93 cm⁻¹, reproduced by native QE matdyn. The stability gate remains failed. Reference DDM uses the existing author/EPW 5 cm⁻¹ cutoff, without clipping signed frequencies.

## 粗电声 / Coarse EPC

![Pb coarse EPC](03_coarse_epc/normalized_Cartesian_vertex_intensity.png)

[PDF](03_coarse_epc/normalized_Cartesian_vertex_intensity.pdf)。由实际 216 q × 216 k × 8 × 8 × 3 的 Wannier Cartesian 导数计算，平方和包含所有轨道及位移分量。此处采用保存的对称投影粗数据；相对原生数据的修正量约 9.19×10⁻⁷。横轴为 k 索引，纵轴为 q 索引。

Actual 216 q × 216 k × 8 × 8 × 3 Wannier Cartesian derivatives, summed over orbital/displacement components. The saved symmetry-projected coarse copy differs from native data by about 9.19×10⁻⁷ in relative norm. Axes are k/q indices.

## 细电声 / Fine EPC

![Pb fine EPC](04_fine_epc/normalized_Cartesian_vertex_intensity.png)

[PDF](04_fine_epc/normalized_Cartesian_vertex_intensity.pdf)。实际 3132×3132 个保留电子态之间的三个 Cartesian 分量；每个矩阵元素均参与归并。细输出未做事后对称平均。实际细顶角的全部 48 个空间操作、时间反演和互易性检查通过，最大残差约 4.23×10⁻¹⁵。

All entries of the 3132×3132 selected-state Cartesian vertex array contribute. No output averaging was applied. All 48 spatial operations, time reversal and reciprocity were audited on the actual fine vertices; maximum residual is about 4.23×10⁻¹⁵.

## DDM 最终对称性分解 / Final pairing-irrep decomposition

![Pb pairing irreps](05_ddm_irreps/pairing_symmetry_decomposition.png)

![Pb comparison with author](05_ddm_irreps/comparison_with_author_label_difference.png)

[作者对照 PDF / Comparison PDF](05_ddm_irreps/comparison_with_author_label_difference.pdf)。主导物理单态 A1g≈1.677013，主导物理三重态 A1u≈0.734022，比值约 43.77%。论文约 0.47 的三维奇宇称通道标为 T2u；本次约 0.458966 的通道实际分解为 T1u，真正 T2u≈0.182440。差异保留，没有交换标签。已保留的物理简并子空间通过轨道 Cooper 交换反对称等检查。

Leading physical channels are A1g≈1.677013 and A1u≈0.734022, giving 43.77%. The paper labels its ≈0.47 odd three-dimensional channel T2u; this calculation identifies the ≈0.458966 channel as T1u, while T2u≈0.182440. The unresolved difference is retained. Stored physical degenerate subspaces passed orbital Cooper antisymmetry checks.

λ 为无量纲配对强度，不是 Tc。详细限制见[实现状态](../../docs/12-status-and-provenance.md)。

λ is dimensionless pairing strength, not Tc. See [status and limitations](../../docs/12-status-and-provenance.md).
