# Bi2Pd 输入示例

六原子体相结构取自已有 SOC+D3 优化模型。示例使用24×24×16 SCF、4×4×4 q；这些是用户工作流示范，不是经过本仓库重新证明的收敛推荐。

1. 在 `pseudo/` 放入相容的完全相对论 Bi/Pd 赝势，按实际文件名修改，并记录哈希。
2. 运行 `relax.in`。把输出的最终结构写回 `scf.in`，不能直接沿用最初坐标。
3. SCF 完成后复制相同静态输入到电子和PH独立任务目录，保持可写 scratch 隔离。
4. `ph_init.in` 生成实际q/irrep库存。`ph_q_irrep.in` 中的 q1/irr1 只是一个例子，不代表全部表示。
5. `verify_ph_task.py` 只是基本收敛/错误日志检查；模式覆盖、dvscf、phsave、空间群和频率验收还需完整适配器。

D3修正版必须通过小例符号、相位和MPI回归。无D3分支需同步移除相关设置，并明确是固定几何IFC对照还是独立平衡结构对照。

English: replace pseudopotentials, relax, propagate the final structure, isolate writable PH tasks, and generate the q/irrep inventory. These templates are not an automatic converged-material recipe.
