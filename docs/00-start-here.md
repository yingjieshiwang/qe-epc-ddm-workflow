# 00 从这里开始 / Start here

## 你最终想得到什么

目标是一张“配对对称性—配对强度”表。它来自电子–声子相互作用构成的配对核本征值问题。最大的合格吸引本征值对应这一模型内最强的配对倾向；本征矢是动量、能带组和赝自旋上的配对形状。

“单重态/三重态”在强 SOC 下必须说明基底。这里使用保有 P、T 的共同 Kramers 赝自旋规范；不把任意 DFT 自旋分量或每隔两条带的标签直接当物理判据。额外做轨道 Cooper 张量的交换反对称检查。

## 三种运行层次

1. **教学 demo**：笔记本即可跑，无须 QE。学会读 λ、简并度、残差和表示。`DEMONSTRATION_ONLY` 不是材料预测。
2. **现有 canonical NPZ 的配对求解**：用 `qe-ddm solve`。它检查配对方程、费米交换与宇称，输出 `PAIRING_NUMERICS_ONLY`。它不会自动替你认证原始 g 的空间群/TR、电子拟合和声子稳定性。
3. **真实材料整链**：QE、Wannier、DFPT、原生粗 EPC、细 EPC、实际 g 验证、DDM、表示分解。需要 Linux/HPC 和版本/规范适配。

## 建议学习顺序

先安装并跑 demo。然后理解 `SCF ≠ NSCF`、`H 的对称性 ≠ g 的对称性`、`raw triplet ≠ 物理 triplet`。最后才准备材料和大量集群任务。每个阶段先小例验证，再扩大规模。

## 不应从一张表直接推断什么

- λ 不是温度；Tc 需要明确的频率谱、库仑参数和方程。
- 物理三重态存在或比值较大，不自动证明其压过单态，更不证明实验材料已实现非常规超导。
- 网格、展宽、窗口、频率截止、结构优化与赝势都影响定量结果。
- 体相一致截取的薄层不是重新 relax/SCF/DFPT 的独立 slab。

**English summary.** Start with the analytic demo, then canonical NPZ inputs, then a material-specific upstream calculation. A physical pairing eigenmode is not a Tc prediction or a convergence certificate. With SOC, this implementation requires a common PT/TR Kramers gauge and independently checks orbital Cooper antisymmetry.
