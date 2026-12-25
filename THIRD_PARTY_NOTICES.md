# Third-party notices

- **Quantum ESPRESSO / EPW**: https://www.quantum-espresso.org/ and https://gitlab.com/QEF/q-e . Modified Fortran snapshots derive from QE/EPW and retain GPL-2.0-or-later attribution. The original license is included as `LICENSE` and in the QE source snapshot. Modification context is documented in `patches/README.md`.
- **Wannier90**: https://wannier.org/ . Install separately under its own license; no binaries are redistributed.
- **WannSymm**: use the official implementation and its license. It is a separate prerequisite, not rebranded as this repository's code.
- **Author DDM reference**: https://github.com/ZimengZeng-THU/Resolving-different-superconducting-pairing , commit `5180efe99786516cfef018f65b2b6c3ac0419561`. No explicit repository license was returned during preparation. Original Python files are not vendored here. Cite the method and the original work, DOI `10.1103/PhysRevB.111.094523`.
- **NumPy, SciPy, Numba and Python**: installed as dependencies, each under its own license. The repository does not redistribute their binary distributions.
- **Pseudopotentials**: users provide and cite compatible pseudopotentials. Only structure/input examples are included, not third-party pseudopotential files.

New portable code, documentation and helper modifications in this repository are offered under GPL-2.0-or-later. This statement does not relicense separately distributed upstream packages or unlicensed author files.
