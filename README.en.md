# QE → EPC → DDM: from structural relaxation to pairing symmetry

[Pb 与 Bi₂Pd 结果图集 / Pb and Bi₂Pd result figures](results/README.md)

[中文](README.zh-CN.md) · [English](README.en.md) · [Start here](docs/00-start-here.md) · [Detailed workflow](docs/03-workflow.md)

This repository explains a first-principles research workflow: **Quantum ESPRESSO** for electrons and phonons, **Wannier90 / WannSymm** for symmetry-aware electronic interpolation, **electron–phonon coupling (EPC)**, and the **direct diagonalization method (DDM)** for pairing strengths and irreducible representations.

It provides a portable corrected pairing kernel, metric joint-Wigner–Seitz interpolation, small physical regression tests, input examples, and beginner-oriented documentation. The full scientific workflow is documented from `relax` to the final symmetry-resolved table.

**Run the small example first.** This is not a one-command implementation for arbitrary materials. A production calculation still needs compatible QE/EPW builds, pseudopotentials, an explicit orbital/spin ordering, actual symmetry sewings, coarse EPC data, and cluster-specific adapters. [Implementation status](docs/12-status-and-provenance.md) separates portable features from cluster-tested modules and remaining integration work.

## What each stage means

| Stage | Question | Main output |
|---|---|---|
| relax / vc-relax | Where are the equilibrium atoms and cell? | Geometry, forces, stress |
| SCF | What is the self-consistent electron density? | Density, wavefunctions, Fermi energy |
| NSCF / bands | What are the electronic states on a chosen grid/path? | Eigenvalues and eigenvectors |
| Wannier / WannSymm | Can a compact localized basis interpolate states while respecting symmetry? | H(R), U(k), representations |
| DFPT / ph.x | How do atoms vibrate and how does the potential respond? | Dynamical matrices and dvscf |
| EPC, matrix g | How does a displacement scatter one electronic state into another? | Complex electron–phonon vertices |
| joint-WS | Which periodic images belong together in a three-center interpolation? | Joint nearest images and boundary weights |
| DDM | Which pairing shape has the strongest effective attraction? | Pairing eigenvalues and eigenvectors |
| Irrep decomposition | How does a gap transform under the crystal group? | A1g, A1u, Eu, etc. |

## Quick start without QE

Python 3.10 or later:

```bash
git clone https://github.com/yingjieshiwang/qe-epc-ddm-workflow.git
cd qe-epc-ddm-workflow
python -m venv .venv
```

Activate with `source .venv/bin/activate` on Linux/macOS or `.venv\Scripts\Activate.ps1` in Windows PowerShell, then:

```bash
python -m pip install -e ".[test]"
python -m pytest -q
qe-ddm demo --output runs/toy --threads 2
```

Inspect `runs/toy/result.json`. The eight-point analytic spin-only model demonstrates kernel construction, Fermi constraints, complete degenerate subspaces, and D4h decomposition. **It is not a calculation of Pb, Bi2Pd, or Tc.** The first run includes Numba compilation.

## Full workflow

![Workflow](assets/workflow.png)

After SCF, the electronic and phonon branches can run concurrently. `ph.x` inherits the SCF calculation; it does not need the separate NSCF used for Wannierization. Keep geometry, physical settings, data identities and gauge transformations consistent across the branches.

## Reading order

1. [Concepts and scope](docs/00-start-here.md): what the calculation answers and what it does not.
2. [Installation](docs/01-installation.md): Python, QE, Wannier and HPC dependencies.
3. [Configuration](docs/02-configuration.md): meshes, offsets, units and paths.
4. [Stage-by-stage workflow](docs/03-workflow.md): prerequisites, inputs, outputs and gates.
5. [QE](docs/04-qe.md): relaxation, final SCF, full coarse NSCF and independent bands.
6. [Wannier](docs/05-wannier.md): count states at every k, validate fits, preserve the common gauge.
7. [Phonons](docs/06-phonons.md): q/irrep splitting and complete derivative handoff.
8. [Electron–phonon coupling](docs/07-electron-phonon.md): native coarse vertices, joint-WS and actual fine-g audits.
9. [DDM](docs/08-ddm.md): corrected scalar projection, physical parity domains and complete-cluster symmetry.
10. [Data contract](docs/09-data-contract.md): canonical NPZ inputs and interpretation of outputs.
11. [Troubleshooting](docs/10-troubleshooting.md) and [HPC](docs/11-hpc.md).
12. [Status and provenance](docs/12-status-and-provenance.md): evidence and remaining limitations.

The detailed pages contain Chinese explanations with English summaries and unambiguous commands, array shapes, units and file names.

## Acceleration

- Independent DFPT q/irrep jobs with configurable per-job resources.
- Native direct-q coarse EPC and immutable wavefunction caches, retaining complex vertices and all intergroup scattering.
- Metric joint-WS plus FFT, processed in bounded orbital/site blocks.
- Numba parallel pairing kernels, matrix checkpoints, corrected identity-scalar singlet projection and Arnoldi eigensolvers.
- Hash-bound checkpoints and explicit stage gates rather than relying on a zero process exit.

Acceleration is checked against an independent NumPy kernel, analytic Fourier models and physical exchange tests. No speedup factor is claimed without a measured comparison on the same input.

## Scope and benchmark limitations

The physical channel construction targets **nonmagnetic SOC systems with both inversion P and time reversal T**. Portable character tables cover D4h and Oh. Production symmetry actions must use actual electronic frames and sewings; the toy spin representation is not a material adapter.

The Pb author-parameter comparison gives leading A1g≈1.6770 and A1u≈0.7340, close to the published rounded values ≈1.72 and ≈0.75. A T1u/T2u correspondence remains unresolved. Independent-path interpolation and small imaginary-frequency limitations of that reference branch remain documented. This is **not** complete agreement with every published irrep or a converged material prediction.

The dimensionless pairing eigenvalue λ is not Tc. Symmetry passing does not establish convergence in meshes, broadening, electronic interpolation or phonon cutoffs.

## Attribution and licensing

Author reference: [ZimengZeng-THU/Resolving-different-superconducting-pairing](https://github.com/ZimengZeng-THU/Resolving-different-superconducting-pairing), commit `5180efe99786516cfef018f65b2b6c3ac0419561`; [Phys. Rev. B 111, 094523](https://doi.org/10.1103/PhysRevB.111.094523).

Upstream author Python files without an explicit redistribution license are linked rather than vendored. The portable mathematics, drivers, tests and documentation are in `src/`, `tests/` and `docs/`. QE/EPW patches retain provenance and build limitations in [patches/README.md](patches/README.md).

[GPL-2.0-or-later](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md)
