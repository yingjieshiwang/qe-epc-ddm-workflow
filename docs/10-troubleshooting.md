# 10 排错 / Troubleshooting

| 现象 | 先看哪里 | 正确处理 |
|---|---|---|
| SCF 慢、残差震荡 | mixing、展宽、金属积分、并行对角化 | 小幅调参并保留输入，不以时间猜收敛 |
| NSCF 比 bands 慢 | 全 k 点数、候选带数、波函数写盘 | 比较实际工作量，不把路径点和全网格混同 |
| Wannier 训练点好、路径差 | 独立路径、窗口带数、网格 | 改进窗口/网格，不能只靠对称化 |
| H 对称而 g 不对称 | U 两端、旧波函数、q 映射 | 回查规范和导出，不只检 H |
| 粗 g 好、细 g 正反不等 | joint-WS 联合像、边界、offset | 极简直接 Fourier/FFT 对照 |
| PH 缺 q 或 irrep | inventory、恢复状态、q 星 | 按完整映射补齐，不拼不兼容 q 点 |
| D3 几乎无影响 | 固定几何或重优化、D3 开关、实际二进制 | 明确受控比较对象，验证 IFC 差值 |
| raw triplet 很大、Fermi≈2 | 偶宇称冗余空间 | 投影物理域后重求，不能调宽残差 |
| 简并态单矢量不像某表示 | 完整简并簇与 SVD | 检查整个空间闭合，逐分量物理审计 |
| 归一 λ 为负或很大 | MP1 DOS、谱正性、单位 | DOS 非正时不采用绝对 λ |
| 作业 RUN 但无主计算进度 | 等待上游文件、I/O、初始化 | 用阶段 state 与任务计数判断 |
| 中途退出丢失数小时读取 | checkpoint 是否原子提交 | 分块保存，匹配源/模型哈希后恢复 |

不要通过取频率绝对值、改零软模、交换 irrep 标签或删除失败文件让图表变好看。作者参数参考分支可以单独保留，但必须明确它与严格质量门槛的区别。

**English summary.** Diagnose by the failed quantity and data boundary. A physical-domain failure, interpolation mismatch, bad normalization and scheduler wait are different problems. Preserve original failures and never silently relabel modes or soften gates.
