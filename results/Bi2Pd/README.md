# Bi₂Pd 结果图 / Bi₂Pd result figures

[返回图集 / Gallery](../README.md)

体相主结果采用六原子常规胞，SOC+D3，电子网格 20×20×16，DFPT q 网格 4×4×4，68 个 Wannier 轨道（Bi:s,p；Pd:s,p,d，不含 Bi d）。这不是早期 24×24×16 或 3×3×3 的版本。

Bulk figures use the six-atom conventional cell, SOC+D3, electronic grid 20×20×16, DFPT grid 4×4×4 and 68 Wannier orbitals. These are not the earlier 24×24×16 or q=3×3×3 versions.

## 结构与电子能带 / Structure and electronic bands

![Bi2Pd structure](bulk/00_structure/structure.png)

[常规胞与三原子原胞 / Conventional vs primitive cell](bulk/00_structure/conventional_vs_primitive.png)

![Bi2Pd DFT](bulk/01_bands/DFT_bands_pm6eV.png)

[DFT PDF](bulk/01_bands/DFT_bands_pm6eV.pdf)。保持已保存的 VASPKIT 路径顺序，能量相对于本版 SCF 费米能。

Saved VASPKIT path ordering is retained; energies are relative to this calculation's SCF Fermi level.

## Wannier 对照 / Wannier comparison

![Original Wannier](bulk/02_wannier/DFT_original_Wannier_pm6eV.png)

![WannSymm](bulk/02_wannier/DFT_WannSymm_pm6eV.png)

![WannSymm near EF](bulk/02_wannier/DFT_WannSymm_nearEF.png)

以上分别为原始 Wannier、对称化 Wannier 的宽窗口和近费米能对照。路径 EF±0.2 eV 最大误差约 0.6445 meV（原始）和 3.2123 meV（对称化）。严格局域化/解纠缠收敛标志仍为 false；路径拟合不等于波函数身份或材料网格收敛的证明。

Independent path errors within EF±0.2 eV are about 0.6445 meV before and 3.2123 meV after symmetrization. Strict localization/disentanglement convergence flags remain false. Energy agreement is not proof of wavefunction identity or material-grid convergence.

## 声子 / Phonons

![Bi2Pd phonons](bulk/03_phonons/phonons_D3_Huang.png)

[PDF](bulk/03_phonons/phonons_D3_Huang.pdf)。图为当前 EPC 使用的 IFC：空间群、平移、Born–Huang 旋转和零应力 Huang 约束；不是未经求和规则修正的原始 DFPT 谱。未裁剪负频率。路径上的 P* 保留此前指定的坐标，不是新定义的标准 BCT P 点。此图为 D3 分支，没有把已失效的旧无 D3 图当成当前对照。

The IFC used for EPC includes spatial, translation, Born–Huang rotation and zero-stress Huang constraints. This is not the unconstrained raw DFPT spectrum. Signed frequencies are retained. P* preserves the previously requested coordinates rather than defining a standard BCT P point. This is the D3 branch.

## DDM 用粗、细电声耦合 / Coarse and fine EPC for DDM

![Bi2Pd coarse EPC](bulk/04_coarse_epc/normalized_DDM_vertex_intensity.png)

![Bi2Pd fine EPC](bulk/05_fine_epc/normalized_DDM_vertex_intensity.png)

粗图来自 k4/q4 费米壳层预览、已按 PT/TR 修复分组的 44 个 Kramers 对节点；细图来自共同 PT/TR 旋转规范下的 3952 个节点，保留全部组间散射及 18 个模式。两图均对自旋/模式平方和归并，使用原文件约定，不含 DOS 权重。每幅图独立归一化，不能通过颜色直接比较粗细耦合强度。

The coarse figure uses the 44 PT/TR-repaired Kramers-pair nodes of the k4/q4 Fermi-shell preview; the fine figure uses 3952 nodes in the common rotated PT/TR frame, including all intergroup scattering and 18 modes. Spin/mode components are summed using each stored convention, without DOS weights. Independent normalization prevents absolute coarse/fine comparisons by color.

细数据的全保留态对时间反演/互易性关联张量检查通过，相对残差约 3.58×10⁻⁵；空间协变检查范围为保存的 16 个有向散射、32 操作完整轨道，不是所有 k/q 块的空间群全检。不能把配对态全群检查说成所有细 g 的空间全检。

Exhaustive retained-pair TR/reciprocity correlation-tensor checks give about 3.58×10⁻⁵. Spatial covariance was checked on the saved complete 16-direction/32-operation orbit, not every k/q block. Full-group checks of pairing states do not imply exhaustive spatial checks of all fine vertices.

## DDM 最终物理通道 / Final physical pairing channels

![Bulk pairing irreps](bulk/06_ddm_irreps/validated_pairing_channels.png)

[PDF](bulk/06_ddm_irreps/validated_pairing_channels.pdf)。主导 A1g≈1.020356，主导物理三重态 A1u≈0.098681，比例约 9.6712%。图中采用已保留本征谱中每个表示的最强合格值。旧未筛选约 0.5051 的 triplet-block 解未通过轨道 Cooper 费米交换约束，不放入物理三重态图。

Leading channels are A1g≈1.020356 and physical A1u≈0.098681, ratio ≈9.6712%. Bars are the strongest validated values per irrep within the retained spectrum. The old unfiltered ≈0.5051 triplet-block solution failed orbital Cooper antisymmetry and is excluded.

## 层状模型 / Layer models

![Leading channels](leading_validated_channels.png)

单层至四层是从同一体相电子、IFC 和电声导数一致截取、加真空的 bulk-cut 模型，没有重新做 slab 弛豫、SCF 或 DFPT。单层和双层电子/细 q 网格为 20×20×1。比较受到模型、DOS 和费米面采样影响，不能据此宣称收敛的厚度规律。

These vacuum layer models consistently cut the electronic Hamiltonian, IFC and EPC derivatives from bulk; they are not new self-consistent slabs. Monolayer/bilayer fine grids are 20×20×1. This is not a converged thickness trend.

| 模型 / Model | 能带 / Bands | 声子 / Phonons | 合格 DDM 分解 / Validated irreps |
|---|---|---|---|
| 单层 / Monolayer | [图](layers/monolayer/electron_bands.png) | [图](layers/monolayer/phonon_bands.png) | [图](layers/monolayer/validated_pairing_channels.png) |
| 双层 / Bilayer | [图](layers/bilayer/electron_bands.png) | [图](layers/bilayer/phonon_bands.png) | [图](layers/bilayer/validated_pairing_channels.png) |
| 三层 / Three layers | [图](layers/3layers/electron_bands.png) | [图](layers/3layers/phonon_bands.png) | 此图集未提供 / Not available here |
| 四层 / Four layers | [图](layers/4layers/electron_bands.png) | [图](layers/4layers/phonon_bands.png) | 此图集未提供 / Not available here |

单层和双层实际细 g 的全保留态对空间/TR/互易性检查均通过。三、四层没有在本图集中提供通过完整验收的 DDM 数值，缺失不能当成零。

Monolayer/bilayer actual fine vertices passed spatial/TR/reciprocity checks over all selected pairs. Missing validated three/four-layer DDM values are not zero.

| 固定模型刚性 EF 扫描 / Rigid EF scan | 单重态/三重态比 / Ratio | 强度与 DOS / Strengths and DOS |
|---|---|---|
| 单层 / Monolayer | [图](layers/monolayer/rigid_EF_scan_ratio.png) | [图](layers/monolayer/rigid_EF_scan_strengths_DOS.png) |
| 双层 / Bilayer | [图](layers/bilayer/rigid_EF_scan_ratio.png) | [图](layers/bilayer/rigid_EF_scan_strengths_DOS.png) |

扫描不是掺杂后的重新自洽计算；MP1 DOS 非正的点不采用绝对 λ。λ 为无量纲配对强度，不是 Tc。

Scans shift EF within the fixed model rather than recomputing doped SCF/DFPT. Absolute λ is not accepted where MP1 DOS is nonpositive. λ is dimensionless pairing strength, not Tc.
