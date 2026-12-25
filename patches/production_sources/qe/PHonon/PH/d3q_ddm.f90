! Copyright (C) 2026. Distributed under the GNU GPL v2 or later, as QE.
! Classical D3 Hessian at a q commensurate with a periodic supercell.
! The energy and analytic gradients are the unchanged QE 7 DFT-D3 routines.
MODULE d3q_ddm
  USE kinds, ONLY: DP
  IMPLICIT NONE
CONTAINS
  SUBROUTINE d3q_hessian(nat, lattice, xyz, numbers, qcr, mesh, step, hessian)
    USE constants, ONLY: tpi
    USE dftd3_qe, ONLY: dftd3, dftd3_pbc_gdisp
    INTEGER, INTENT(IN) :: nat, numbers(nat), mesh(3)
    REAL(DP), INTENT(IN) :: lattice(3,3), xyz(3,nat), qcr(3), step
    COMPLEX(DP), INTENT(OUT) :: hessian(3,nat,3,nat)
    REAL(DP), ALLOCATABLE :: coords(:,:), gp(:,:), gm(:,:)
    INTEGER, ALLOCATABLE :: atomnum(:), shift(:,:)
    REAL(DP) :: supercell(3,3), inverse(3,3), frac(3), wrapped(3,nat)
    REAL(DP) :: stress(3,3), det, saved
    INTEGER :: i, j, k, cell, ncell, ns, ia, ja, a, b, offset, unitcell
    COMPLEX(DP) :: phase, gauge
    IF (ANY(mesh < 1) .OR. step <= 0._DP) CALL errore('d3q_hessian','Bad mesh or step',1)
    IF (MAXVAL(ABS(qcr*mesh-NINT(qcr*mesh))) > 1.d-7) &
      CALL errore('d3q_hessian','q is not commensurate with D3 supercell',1)
    ! Obtain fractional coordinates and retain integer atom-image relabelings.
    inverse(1,:) = [lattice(2,2)*lattice(3,3)-lattice(3,2)*lattice(2,3), &
                    lattice(3,2)*lattice(1,3)-lattice(1,2)*lattice(3,3), &
                    lattice(1,2)*lattice(2,3)-lattice(2,2)*lattice(1,3)]
    inverse(2,:) = [lattice(2,3)*lattice(3,1)-lattice(3,3)*lattice(2,1), &
                    lattice(3,3)*lattice(1,1)-lattice(1,3)*lattice(3,1), &
                    lattice(1,3)*lattice(2,1)-lattice(2,3)*lattice(1,1)]
    inverse(3,:) = [lattice(2,1)*lattice(3,2)-lattice(3,1)*lattice(2,2), &
                    lattice(3,1)*lattice(1,2)-lattice(1,1)*lattice(3,2), &
                    lattice(1,1)*lattice(2,2)-lattice(2,1)*lattice(1,2)]
    det = DOT_PRODUCT(lattice(:,1), inverse(1,:))
    IF (ABS(det)<1.d-12) CALL errore('d3q_hessian','Singular lattice',1)
    inverse = inverse/det
    ALLOCATE(shift(3,nat))
    DO a=1,nat
      frac=MATMUL(inverse,xyz(:,a))
      shift(:,a)=FLOOR(frac+1.d-12)
      wrapped(:,a)=MATMUL(lattice,frac-shift(:,a))
    END DO
    ncell=PRODUCT(mesh); ns=nat*ncell
    ALLOCATE(coords(3,ns),gp(3,ns),gm(3,ns),atomnum(ns))
    supercell=lattice
    DO i=1,3
      supercell(:,i)=lattice(:,i)*mesh(i)
    END DO
    cell=0; unitcell=0
    DO k=0,mesh(3)-1
      DO j=0,mesh(2)-1
        DO i=0,mesh(1)-1
          offset=cell*nat
          IF (i==0.AND.j==0.AND.k==0) unitcell=offset
          DO a=1,nat
            coords(:,offset+a)=wrapped(:,a)+MATMUL(lattice,REAL([i,j,k],DP))
            atomnum(offset+a)=numbers(a)
          END DO
          cell=cell+1
        END DO
      END DO
    END DO
    hessian=(0._DP,0._DP)
    DO a=1,nat
      DO ia=1,3
        saved=coords(ia,unitcell+a)
        coords(ia,unitcell+a)=saved+step
        CALL dftd3_pbc_gdisp(dftd3,coords,atomnum,supercell,gp,stress)
        coords(ia,unitcell+a)=saved-step
        CALL dftd3_pbc_gdisp(dftd3,coords,atomnum,supercell,gm,stress)
        coords(ia,unitcell+a)=saved
        cell=0
        DO k=0,mesh(3)-1
          DO j=0,mesh(2)-1
            DO i=0,mesh(1)-1
              offset=cell*nat
              phase=EXP(CMPLX(0._DP,-tpi*DOT_PRODUCT(qcr,REAL([i,j,k],DP)),DP))
              DO b=1,nat
                gauge=EXP(CMPLX(0._DP,tpi*DOT_PRODUCT(qcr,REAL(shift(:,b)-shift(:,a),DP)),DP))
                DO ja=1,3
                  ! g is dE/dx in Hartree/bohr. 2 Ha->Ry cancels central 2h.
                  hessian(ia,a,ja,b)=hessian(ia,a,ja,b) &
                     +(gp(ja,offset+b)-gm(ja,offset+b))*phase*gauge/step
                END DO
              END DO
              cell=cell+1
            END DO
          END DO
        END DO
      END DO
    END DO
    DEALLOCATE(coords,gp,gm,atomnum,shift)
  END SUBROUTINE d3q_hessian
END MODULE d3q_ddm
