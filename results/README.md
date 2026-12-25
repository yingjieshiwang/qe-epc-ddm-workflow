# 计算结果图集 / Material result figures

[Pb（铅）](Pb/README.md) · [Bi₂Pd：体相与层状模型](Bi2Pd/README.md)

本次按要求只发布图片及图注：PNG 用于网页查看，已有或新生成的 PDF 用于下载。这里不包含原始矩阵、波函数、NPY/NPZ、CSV 或计算检查点。图中的数值来自已有计算；本次整理没有重新运行 SCF、DFPT 或 DDM。

Only figures and captions are published here. PNG files support browser viewing; available PDFs support export. Raw matrices, wavefunctions, numerical archives and checkpoints are not included. Figures use existing calculations, without a new SCF, DFPT or DDM run.

| 计算阶段 / Stage | Pb | Bi₂Pd 体相 / Bulk |
|---|---|---|
| 电子能带与 Wannier / Electronic bands and Wannier | [DFT/Wannier 对照](Pb/01_bands_and_wannier/electron_Wannier_comparison.png) | [DFT](Bi2Pd/bulk/01_bands/DFT_bands_pm6eV.png) · [WannSymm](Bi2Pd/bulk/02_wannier/DFT_WannSymm_pm6eV.png) |
| 声子 / Phonons | [声子谱](Pb/02_phonons/phonon_dispersion.png) | [D3 + Huang 声子谱](Bi2Pd/bulk/03_phonons/phonons_D3_Huang.png) |
| DDM 用粗电声 / Coarse EPC | [Cartesian 顶角强度](Pb/03_coarse_epc/normalized_Cartesian_vertex_intensity.png) | [粗网格顶角强度](Bi2Pd/bulk/04_coarse_epc/normalized_DDM_vertex_intensity.png) |
| DDM 用细电声 / Fine EPC | [细网格 Cartesian 顶角](Pb/04_fine_epc/normalized_Cartesian_vertex_intensity.png) | [细网格 DDM 顶角](Bi2Pd/bulk/05_fine_epc/normalized_DDM_vertex_intensity.png) |
| DDM 对称性分解 / Pairing irreps | [分解结果](Pb/05_ddm_irreps/pairing_symmetry_decomposition.png) · [作者对照](Pb/05_ddm_irreps/comparison_with_author_label_difference.png) | [通过物理检查的通道](Bi2Pd/bulk/06_ddm_irreps/validated_pairing_channels.png) |

电声图绘制存储顶角的分量平方和，并将所有元素归入最多 96×96 个均值格子；每幅图独立归一化。颜色不是 λ、α²F 或 Tc，不同材料、粗细网格的颜色不能直接定量比较。横纵坐标是原始索引顺序，不是高对称 k 路径。详细数据约定及验收范围见各材料图注。

EPC panels show component-summed squared stored vertices, averaged into at most 96×96 bins and normalized separately. Colors are not λ, α²F or Tc; do not compare absolute colors across materials, conventions or grids. Axes use stored index ordering rather than a high-symmetry k path.
