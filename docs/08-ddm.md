# 08 DDM 与物理筛选 / DDM and physical domains

## 输入已在哪一层规范

每个 joint node 是 `(k, Kramers双重态组)`，每节点有两个赝自旋。同一 k 可以有多个组，**所有节点之间的散射都保留**。不能只取 1–2、3–4 各自内部而删掉组间矩阵。

生产适配器先构造共同 PT/TR 帧，同步旋转 g、波函数和空间/TR sewing。`inverse_nodes` 给出节点在 k→−k 下的对应。只有确认反演在规范内为赝自旋标量、TR sewing 与约定 J 一致，才能用简单 even/odd 节点投影。

## 核与投影

本实现的密度形式块为：

```text
V[i,a,b; j,c,d] = -2 Σν G[i,j,a,c,ν] conj(G[i,j,b,d,ν]) weight[j,c]
```

其与轨道 Cooper 配对方程的转换按明确的 J 基底进行。单态是 `I/sqrt(2)` 的 scalar identity 子空间，三态是文档中给出的三个正交无迹矩阵。旧代码选错变换块的问题不保留为生产算法；用 Pauli 小例的单态核 `−6` 检验此修正。

费米约束先限制到 even-singlet / odd-triplet 物理域，再求谱。TRIM 节点不存在独立的 odd 自由度。未限制的 raw triplet 只作诊断；偶宇称 raw 分量的交换反对称残差可达到 2，不能混入物理表格。

## 为什么使用 nonsymmetric Arnoldi

核右乘积分权重后一般不是普通欧氏内积下的 Hermitian 矩阵。不要为了调用 `eigh` 而任意平均 `V` 和 `V†`。这里保留原方程，用右本征矢和 `which='SR'`；非常小的教学矩阵可以用完整一般 `eig`。极弱高斯尾和简并噪声会使稠密求解不稳定，生产需要原方程复核与 Arnoldi 重试。

## 简并态如何检查

对完整复本征簇构造固定维数的 Hermitian SVD 基，而不是从任意本征矢的极小实/虚部分做无阈值 Gram–Schmidt。检查丢弃奇异值及原子空间重建残差。逐个基分量检查原方程、轨道 Cooper 交换反对称、所需宇称和作者原子自旋约定，再对整个简并空间施加全部空间操作和特征标分解。

便携 `solve` 当前执行原方程、独立轨道 Fermi 与宇称检查。作者自旋约定和真实材料全部空间操作需要上游实际帧适配器，因此其状态为 `PAIRING_NUMERICS_ONLY`。不能把它改名为“全部材料检查通过”。

**English summary.** Use joint `(k,doublet)` nodes and retain intergroup scattering. The corrected scalar is the identity projection. Project onto physical exchange domains before solving the generally nonsymmetric weighted kernel. Audit complete degenerate eigenspaces, not arbitrary individual vectors. Portable `solve` is deliberately narrower than production material certification.
