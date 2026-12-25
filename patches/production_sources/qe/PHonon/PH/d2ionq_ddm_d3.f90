! Isolated QE7 D3 interface: QE Fourier convention and compact commensurate cell.
SUBROUTINE d2ionq_dispd3(alat,nat,at,q,der2disp)
 USE kinds, ONLY: DP
 USE io_global, ONLY: stdout,ionode,ionode_id
 USE ions_base, ONLY: tau,ityp,atm
 USE mp_images, ONLY: intra_image_comm
 USE mp, ONLY: mp_bcast
 USE dftd3_api, ONLY: get_atomic_number
 USE dftd3_qe, ONLY: dftd3
 USE d3q_ddm, ONLY: d3q_hessian
 IMPLICIT NONE
 INTEGER,INTENT(IN)::nat
 REAL(DP),INTENT(IN)::alat,at(3,3),q(3)
 COMPLEX(DP),INTENT(OUT)::der2disp(3,nat,3,nat)
 INTEGER::mesh(3),numbers(nat),i,n
 REAL(DP)::qcr(3),qcwork(3),latwork(3,3)
 qcr=MATMUL(TRANSPOSE(at),q)
 qcwork=qcr;latwork=at*alat
 ! For q=(t,t,0), columns (a1,a2-a1,a3) are a unimodular basis.
 ! q becomes (t,0,0); n rather than n*n cells suffice. Atomic coordinates
 ! are unchanged; d3q_hessian retains the atom-image relabeling phases.
 IF(ABS(qcr(1)-qcr(2))<1.d-10.AND.ABS(qcr(3))<1.d-10)THEN
  latwork(:,2)=(at(:,2)-at(:,1))*alat
  qcwork(2)=0._DP
 ENDIF
 DO i=1,3
  DO n=1,48
   IF(ABS(qcwork(i)*n-NINT(qcwork(i)*n))<1.d-7)EXIT
  ENDDO
  IF(n>48)CALL errore('d2ionq_dispd3','D3 needs rational q with denominator <=48',1)
  mesh(i)=n
 ENDDO
 DO i=1,nat
  numbers(i)=get_atomic_number(TRIM(atm(ityp(i))))
 ENDDO
 der2disp=(0._DP,0._DP)
 IF(ionode)THEN
  WRITE(stdout,'(/,5x,A)')'DDM-D3: QE7 corrected plus-phase compact-cell interface 20261127'
  WRITE(stdout,'(5x,A,I3,A,L1)')'D3 version=',dftd3%version,'; threebody=',.NOT.dftd3%noabc
  WRITE(stdout,'(5x,A,3I5,A,I8)')'D3 supercell=',mesh,'; atoms=',nat*PRODUCT(mesh)
  WRITE(stdout,'(5x,A,3F16.10)')'D3 q (original crystal)=',qcr
  WRITE(stdout,'(5x,A,3F16.10)')'D3 q (internal crystal)=',qcwork
 ENDIF
 ! The reusable gradient helper returns -q. QE d2ionq_disp and the
 ! Cartesian-to-pattern interface require +q: conjugate exactly once here.
 CALL d3q_hessian(nat,latwork,tau*alat,numbers,qcwork,mesh,2.d-4,der2disp)
 der2disp=CONJG(der2disp)
 IF(ionode)WRITE(stdout,'(5x,A,ES16.7)')'D3 Hessian max (Ry/bohr^2)=',MAXVAL(ABS(der2disp))
 CALL mp_bcast(der2disp,ionode_id,intra_image_comm)
END SUBROUTINE
