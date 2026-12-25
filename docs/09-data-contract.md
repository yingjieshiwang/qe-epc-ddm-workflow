# 09 canonical NPZ 输入与输出 / Data contract

```bash
qe-ddm solve canonical_input.npz --output runs/material_pairing --threads 8
```

NPZ 使用 `allow_pickle=False` 读取。每项是普通数值数组：

| key | 形状 | 含义 |
|---|---|---|
| `G_author_input` | `(N,N,2,2,M)` complex | 共同规范的节点/赝自旋/模式矩阵；已经包含作者适配器的频率因子 |
| `weights` | `(N,2)` float | 核的 Gaussian 积分权重，两个 Kramers 分量已一致平均 |
| `inverse_nodes` | `(N,)` int | k→−k 的 0-based involutive permutation |
| `node_frames` | `(N,2,Norb)` complex | 每行是该赝自旋态在相邻 ↑↓ 原子自旋轨道中的系数 |
| `DOS_normalization_factor` | scalar >0 | 作者归一化因子，Gaussian DOS / MP1 DOS |

两个 N 轴的精确定义沿用现有生产适配器：`(initial joint node, final joint node, initial pseudospin, final pseudospin, mode)`。节点包含 k 与双重态组；不是只含 k。生产适配器的转置、频率权重及单位需通过字面配对方程核对，不能根据数组外形猜。

## 上游必须另外保存

SCF/NSCF 网格与 offset、k/q fractional 坐标、组带号、EF、能量单位、频率和质量归一化、完整 U(k)、空间/TR sewing、实际 g 质量报告，以及所有源文件与二进制哈希。便携 NPZ 本身不能取代这些证据。

## 输出

- `kernels.npz`：原始 full、scalar singlet、triplet 矩阵。
- `leading_gap_subspaces.npz`：完整主导物理本征簇的 Hermitian 基。
- `result.json`：λ、简并度、比值与每分量残差。

`DEMONSTRATION_ONLY` 表示解析教学模型；`PAIRING_NUMERICS_ONLY` 表示已给 canonical 输入上的配对求解。二者均不会自动宣布 `material_quality_certified=true`。

λ 使用 `−Re(eigenvalue) × DOS_normalization_factor`，正值是本模型约定下的吸引强度。若缺少某个物理域或未解析表示，留空/缺项，不能填成零。

**English summary.** The five NPZ arrays define a canonical pairing calculation, not raw EPW data. The frequency factor, orientation, adjacent spin ordering and shared gauge are mandatory. Preserve upstream meshes, mappings, sewings, units and validation evidence separately.
