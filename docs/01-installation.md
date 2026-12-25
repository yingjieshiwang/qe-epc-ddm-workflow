# 01 安装 / Installation

## 本机最小环境

Python ≥3.10，NumPy、SciPy、Numba。先建独立环境，不要改系统 Python：

```bash
python -m venv .venv
source .venv/bin/activate
python -m pip install -e ".[test]"
python -m pytest -q
qe-ddm doctor
qe-ddm demo --output runs/toy --threads 2
```

Windows 的激活命令是 `.venv\Scripts\Activate.ps1`。若 PowerShell 策略阻止激活，可直接调用 `.venv\Scripts\python.exe -m qe_ddm.cli demo --output runs/toy`，无需为了此包全局降低执行策略。

## 真实材料依赖

| 程序 | 用途 | 要检查什么 |
|---|---|---|
| QE pw.x / ph.x / q2r.x / matdyn.x | 电子与 DFPT | 同一兼容安装；D3 修正与 MPI 已验证 |
| pw2wannier90.x | QE→Wannier 接口 | 能读实际 QE 波函数版本 |
| Wannier90 | 局域轨道 | spinor 设置、num_wann、窗口 |
| 官方 WannSymm | 电子对称化 | 原子表示、扩展 R 支撑、TR |
| 作者派生原生 EPW / direct-q | 粗电声 | 对称初始化、完整复 g、q 映射与 MPI 回归 |
| Linux MPI / BLAS / FFT | 并行执行 | 避免线程过订阅 |
| 可选 spglib / matplotlib | 对称盘点与图 | 原子坐标容差和能量零点 |

本仓库不分发大型二进制和赝势。`patches/` 给出已有修改的源码快照/补丁及明确基线；其中 direct-q 高性能导出依赖本组上游派生构建，不能仅用一个初始化补丁就宣称得到完整导出器。

配置示例：

```bash
qe-ddm doctor examples/material-config.json
qe-ddm plan examples/material-config.json
```

程序未找到时，设置配置中的可执行文件或环境变量。`doctor` 只检查路径，不能代替对真实小体系的 MPI、D3 符号和波函数格式测试。

**English summary.** Use an isolated Python environment. The demo works without DFT. Real materials require compatible QE, Wannier90, WannSymm and native EPC installations. Patches document their actual baselines; do not assume a stock EPW binary exports the required complex vertices.
