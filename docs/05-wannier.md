# 05 Wannier、窗口与共同规范 / Wannier and gauge

## 先数带，再优化窗口

`num_wann` 是目标局域轨道维数，`num_bands` 是候选 DFT 态数。SOC spinor 一个态不是可以任意重复两遍的“自旋简并带”。轨道投影、候选带和冻结窗口均需逐 k 计数。

对每个 k 至少满足：外窗口中可用态数 ≥ `num_wann`；冻结窗口态数 ≤ `num_wann`。还要检查排除的深带、能量零点和目标能区。先看真实 eig 文件，而不是按一张能带图估计。

```bash
python tools/count_wannier_window.py seed.eig --num-wann 68 \
  --outer -10 20 --frozen -2 2 --fermi 14.0
```

以上仅演示命令格式；窗口值必须换成实际体系。`--fermi` 会把绝对 eig 值转换成相对 EF 的能量后计数。

## 对称化 H 不足以保证 g

Wannier90 给出局域模型和 Bloch→Wannier 变换。为明确实际原子自旋表示，可在完整子空间内做原子投影规范转换，再用官方 WannSymm 对称化。保留扩展后的 R 支撑与完整 U(k)。

g 必须在两个电子端一致变换：

```text
g_W(k,q) = U(k+q)† g_DFT(k,q) U(k)
```

细网格 H 的本征矢、g 的带基投影、空间群 sewing、TR sewing 和 DDM 的 PT/TR 帧必须属于相同规范。仅替换 `hr.dat` 而沿用旧 g 或旧波函数是不成立的交接。

## 必须保存的证据

- 每个 k 的外/冻结窗口计数；局域化/解纠缠收敛。
- 独立路径 DFT/Wannier 对照和目标能区误差，不能只检训练点。
- 全部实际操作下的 H 协变和子空间闭合。
- U(k)、轨道顺序、中心、胞移及文件哈希。

**English summary.** Count window states at every k. Training-point agreement is not an independent interpolation test. Apply the same complete subspace transformation to both electronic ends of g and use matching frames and symmetry sewings throughout.
