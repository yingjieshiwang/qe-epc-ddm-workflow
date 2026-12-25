  !
  ! Copyright (C) 2010-2016 Samuel Ponce', Roxana Margine, Carla Verdi, Feliciano Giustino
  ! Copyright (C) 2007-2009 Jesse Noffsinger, Brad Malone, Feliciano Giustino
  !
  ! This file is distributed under the terms of the GNU General Public
  ! License. See the file `LICENSE' in the root directory of the
  ! present distribution, or http://www.gnu.org/copyleft.gpl.txt .
  !
  !
  !---------------------------------------------------------------------
  SUBROUTINE elphel2_shuffle( npe, imode0, dvscfins, gmapsym, eigv, isym, xq0, timerev,iq_cart,nc_all )
  !---------------------------------------------------------------------
  !!
  !! Calculation of the electron-phonon matrix elements el_ph_mat
  !! <\psi(k+q)|dV_{SCF}/du^q_{i a}|\psi(k)>
  !!
  !! Written by Feliciano Giustino based on the routine PH/elphon.f90/elphel.
  !! Main difference w.r.t. to original routine is gauge fixing,
  !! shuffle (umklapp) mode and all-q implementation.
  !!
  !! Shuffle mode implemented on may 7 2006
  !!
  !! Nota Bene: this SUBROUTINE is intended only for one proc per pool,
  !! i.e. with no G-vector parallelization (some work on the igkq is
  !! required for that in the g-mapping)
  !!
  !! In order to allow a pool reading the wfc file of another
  !! pool, I had to modify the bound npwx in PW/n_plane_waves.f90
  !! which is now the max across all pools. In this way lrwfc is
  !! the same for all pools.
  !!
  !! RM - Nov/Dec 2014
  !! Imported the noncolinear case implemented by xlzhang
  !!
  !! SP - Nov 2015
  !! We want g(k,Sq) = < k+S(q)(r) | V_S(q)(r) | k(r) >
  !!                 = < k+S(q)(r) | V_q({S|v}^-1 r) | k(r) >
  !!                 = < k+S(q)({S|v}r) | V_q (r) | k({S|v}r) >
  !!
  !! It is important to note that the KB projectors that are applied to the V need
  !! to be computed at (r) and not ({S|v}r). Therefore, for the KB proj (computed in
  !! init_us_2, we need to provide the < Sk+q (r)| and |Sk (r)>.
  !! See Eq. 11.40 and 11.41 of the R. Martin Electronic Structure book.
  !!
  !! Note that in QE Sq is defined as S^-1(q)
  !!
  !! In case of time-reversal
  !! ------------------------
  !!  g(k,-Sq) = < k-S(q)({S|v}r) | V^loc_-q (r) + (V^nloc_q)* | k({S|v}r) >
  !!  where V^loc_{-q} is obtained with setlocq and V^nloc_q = CONGJ(u_pattern)*dvscfins*u_pattern.
  !!  We have to do this splitting because we do not have V^nloc_-q and
  !!  V^loc has to be computed at -q to be mappable with the vkb of the wavefunctions
  !!  computed in init_us_2.
  !!
  !! Roxana Margine - Jan 2019: Updated based on QE 6.3 for US
  !! SP - Sept. 2019: Cleaning
  !!
  !! JL - Feb 2020
  !! Roation of the <k| and <k+q| with SU(2) in the case of noncolin wavefunctions
  !!
  !---------------------------------------------------------------------
  !
  USE kinds,            ONLY : DP
  USE, INTRINSIC :: iso_fortran_env, ONLY : int64
  USE mp_global,        ONLY : my_pool_id,nproc_pool,npool,intra_pool_comm, &
                               inter_pool_comm, inter_image_comm, world_comm
  USE mp,               ONLY : mp_barrier, mp_bcast, mp_sum
  USE io_global,        ONLY : stdout
  USE wavefunctions,    ONLY : evc
  USE io_files,         ONLY : diropn
  USE wvfct,            ONLY : npwx
  USE pwcom,            ONLY : current_spin, lsda, nbnd, nks
  USE cell_base,        ONLY : at, bg
  USE klist_epw,        ONLY : xk_loc, xk_all, isk_loc, et_all
  USE cell_base,        ONLY : tpiba
  USE gvect,            ONLY : g
  USE uspp,             ONLY : vkb, okvan
  USE symm_base,        ONLY : s, ft
  USE modes,            ONLY : u,nmodes
  USE qpoint,           ONLY : xq, npwq
  USE eqv,              ONLY : dvpsi
  USE phcom,            ONLY : evq
  USE units_lr,         ONLY : lrwfc, iuwfc
  USE phus,             ONLY : alphap
  USE lrus,             ONLY : becp1
  USE becmod,           ONLY : calbec
  USE elph2,            ONLY : epmatq,el_ph_mat,igk_k_all,xkq,etq,ngk_all,lower_band, &
                               upper_band, ibndstart, ibndend, nbndep, ngxx, ngxxf, &
                               ng0vec, shift, gmap, g0vec_all_r
  USE fft_base,         ONLY : dffts
  USE constants_epw,    ONLY : czero, cone, ci, zero, eps8
  USE control_flags,    ONLY : iverbosity
  USE klist,            ONLY : nkstot
  USE division,         ONLY : kpointdivision, fkbounds, fkbounds_bnd
  USE kfold,            ONLY : ktokpmq
  USE low_lvl,          ONLY : fractrasl, rotate_cart, s_crystocart
  USE io_epw,           ONLY : readwfc, readkmap
  USE noncollin_module, ONLY : noncolin, npol, nspin_mag
  USE dvqpsi,           ONLY : dvqpsi_us3,adddvscf2,epc_nc_prepare,epc_nc_apply,epc_nc_contract,epc_nc_apply_multi
  USE fft_interfaces,   ONLY : invfft
  USE, INTRINSIC :: ieee_arithmetic, ONLY : ieee_is_finite
  USE uspp_init,        ONLY : init_us_2
  !
  IMPLICIT NONE
  !
  LOGICAL,INTENT(in) :: nc_all
  INTEGER, INTENT(in) :: npe,iq_cart
  !! Number of perturbations for this irr representation
  INTEGER, INTENT(in) :: imode0
  !! Current mode number
  INTEGER, INTENT(in) :: gmapsym(ngxxf)
  !! Correspondence  G->S(G)
  INTEGER, INTENT(in) :: isym
  !! The symmetry which generates the current q in the star
  REAL(KIND = DP), INTENT(in) :: xq0(3)
  !! The first q-point in the star (cartesian coords.)
  COMPLEX(KIND = DP), INTENT(in),TARGET :: dvscfins(dffts%nnr,nspin_mag,npe)
  !! Delta scf potential
  COMPLEX(KIND = DP), INTENT(in) :: eigv (ngxxf)
  !! $e^{iGv}$ for 1...nsym (v the fractional translation)
  LOGICAL, INTENT(in) :: timerev
  !!  true if we are using time reversal
  !
  ! Local variables
  LOGICAL :: exst
  !! logical variable to check file exists
  LOGICAL :: checkpoint_enabled,checkpoint_ok
  INTEGER :: checkpoint_status,nc_batch,nc_status,nc_first,nc_count,nc_j,nc_spin,nc_lower,nc_upper
  CHARACTER(LEN=256) :: checkpoint_dir
  CHARACTER(LEN=64) :: checkpoint_id
  INTEGER::nc_mode_batch,nc_mode_first,nc_modes,nc_mode,nc_columns
  LOGICAL::window_read
  INTEGER,ALLOCATABLE::window_units(:)
  INTEGER(int64)::window_bytes
  CHARACTER(LEN=16) :: nc_env
  COMPLEX(KIND=DP),POINTER :: nc_potential(:,:,:)
  COMPLEX(KIND=DP),ALLOCATABLE :: nc_patterns(:,:),nc_overlap(:,:)
  COMPLEX(KIND=DP),ALLOCATABLE,TARGET :: nc_buffer(:),nc_workspace(:)
  COMPLEX(KIND=DP),POINTER :: nc_wave(:,:,:)
  INTEGER :: ik
  !! Counter on k-points in the pool
  INTEGER :: ik0
  !! Index of the first k-point block in this pool - 1
  INTEGER :: ibnd
  !! Counter on bands
  INTEGER :: jbnd
  !! Counter on bands
  INTEGER :: ipert
  !! Counter on change of Vscf due to perturbations
  INTEGER :: mode
  !! Counter on modes plus pertubations
  INTEGER :: ig
  !! Counter on G-vectors
  INTEGER :: ipooltmp
  !! Index of pool for k
  INTEGER :: ipool
  !! Index of pool for k+q
  INTEGER :: igkq_tmp(npwx)
  !! Correspondence k+q+G <-> G
  INTEGER :: imap
  !! Index in gmap for G-sphere igkq translation with G_0
  INTEGER :: ipol
  !! Counter on polarizations
  INTEGER :: npw
  !! Number of k+G-vectors inside 'ecut sphere'
  INTEGER :: lower_bnd
  !! Lower bounds index after k paral
  INTEGER :: upper_bnd
  !! Upper bounds index after k paral
  INTEGER :: nkk
  !! Index of k-point in the pool
  INTEGER :: nkk_abs
  !! Absolute index of k-point
  INTEGER :: nkq
  !! Index of k+q-point in the pool
  INTEGER :: nkq_abs
  !! Absolute index of k+q-point
  INTEGER :: direct_coverage(nks)
  INTEGER :: opt_max_k, opt_status, opt_unit, opt_calls, opt_npwmax
  CHARACTER(LEN=32) :: opt_env
  CHARACTER(LEN=256) :: opt_name
  REAL(KIND=DP) :: opt_time0, opt_time1, opt_times(5), opt_total0, opt_total1
  INTEGER :: ierr, gindex_unit, gindex_header(4)
  INTEGER(int64) :: gindex_position, gindex_bytes
  !! Error status
  INTEGER, ALLOCATABLE :: igk(:)
  !! Index for k+G
  INTEGER, ALLOCATABLE :: igkq(:)
  !! Index for k+q+G
  ! Local variables for rotating the wavefunctions (in order to use q in the irr wedge)
  REAL(KIND = DP) :: xkqtmp(3)
  !! Temporary k+q vector for KB projectors
  REAL(KIND = DP) :: sxk(3)
  !! Rotated k-point xk
  REAL(KIND = DP) :: zero_vect(3)
  !! Temporary zero vector
  REAL(KIND = DP) :: s_cart(3, 3)
  !! Symmetry matrix in Cartesian basis.
  COMPLEX(KIND = DP) :: su2(2, 2)
  !! SU2 rotation matrix to act WFs
  COMPLEX(KIND = DP) :: su2_no_dagger(2, 2)
  !! SU2 that comes out of find_u, we need the dagger of this, which we assign to su2
  COMPLEX(KIND = DP) :: aux4(npwx * npol, nbnd)
  !! Rotated psi_m,k+q WF by SU(2)
  COMPLEX(KIND = DP) :: aux5(npwx * npol, nbnd)
  !! Rotated psi_nk WF by SU(2)
  COMPLEX(KIND = DP), ALLOCATABLE :: aux1(:, :)
  !! Auxillary wavefunction
  COMPLEX(KIND = DP), ALLOCATABLE :: aux2(:, :)
  !! Auxillary wavefunction
  COMPLEX(KIND = DP), ALLOCATABLE :: aux3(:, :)
  !! Auxillary wavefunction
  COMPLEX(KIND = DP), ALLOCATABLE :: elphmat(:, :, :)
  !! arrays for e-ph matrix elements
  COMPLEX(KIND = DP), EXTERNAL :: zdotc
  !! Important for NAG compiler
  !
  window_read=nc_all
  CALL get_environment_variable('EPW_SINGLE_WINDOW_READ',nc_env,STATUS=nc_status)
  IF (nc_status==0 .AND. LEN_TRIM(nc_env)>0) THEN
    IF (TRIM(nc_env)/='0' .AND. TRIM(nc_env)/='1') &
      CALL errore('epc_window_read','Set EPW_SINGLE_WINDOW_READ to zero or one',1)
    window_read=nc_all .AND. TRIM(nc_env)=='1'
  ENDIF
  window_bytes=0_int64
  IF (window_read) THEN
    ALLOCATE(window_units(nproc_pool*0+npool))
    window_units=0
  ENDIF
  checkpoint_enabled=.FALSE.
  checkpoint_ok=.FALSE.
  IF (nc_all) THEN
    checkpoint_dir=''
    checkpoint_id=''
    CALL get_environment_variable('EPW_SINGLE_CHECKPOINT_DIR',checkpoint_dir,STATUS=checkpoint_status)
    IF (checkpoint_status==0 .AND. LEN_TRIM(checkpoint_dir)>0) THEN
      IF (VERIFY(TRIM(checkpoint_dir),'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_./-')/=0) &
        CALL errore('epc_checkpoint','Unsafe checkpoint directory',1)
      CALL get_environment_variable('EPW_SINGLE_RUN_ID',checkpoint_id,STATUS=checkpoint_status)
      IF (checkpoint_status/=0 .OR. LEN_TRIM(checkpoint_id)/=64) &
        CALL errore('epc_checkpoint','Set 64-character input fingerprint',1)
      IF (VERIFY(checkpoint_id,'0123456789abcdef')/=0) CALL errore('epc_checkpoint','Invalid fingerprint',1)
      checkpoint_enabled=.TRUE.
    ENDIF
  ENDIF
  CALL direct_k_mask(direct_coverage)
  opt_max_k = nks
  opt_calls = 0
  opt_npwmax = 0
  opt_times = 0.d0
  CALL cpu_time(opt_total0)
  CALL get_environment_variable('EPW_BENCH_LOCAL_K',opt_env,STATUS=opt_status)
  IF (opt_status == 0 .AND. LEN_TRIM(opt_env)>0) THEN
    READ(opt_env,*,IOSTAT=opt_status) opt_max_k
    IF (opt_status /= 0 .OR. opt_max_k<1 .OR. opt_max_k>nks) &
      CALL errore('epw_benchmark','invalid EPW_BENCH_LOCAL_K',1)
    WRITE(stdout,'(5x,a,i8)') 'BENCHMARK ONLY: local k points = ',opt_max_k
  ENDIF
  IF (nc_all) THEN
    epmatq(:,:,:,:,iq_cart)=czero
  ELSE
    IF (opt_max_k<nks) el_ph_mat(:,:,opt_max_k+1:nks,:)=czero
  ENDIF
  ALLOCATE(elphmat(nbndep, nbndep, npe), STAT = ierr)
  IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error allocating elphmat', 1)
  IF (okvan) THEN
  ALLOCATE(aux1(dffts%nnr, npol), STAT = ierr)
  IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error allocating aux1', 1)
  ENDIF
  ALLOCATE(aux2(npwx * npol, nbnd), STAT = ierr)
  IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error allocating aux2', 1)
  elphmat(:, :, :) = czero
  IF (ALLOCATED(aux1)) aux1(:, :) = czero
  aux2(:, :) = czero
  zero_vect = zero
  xkq(:, :) = zero
  !
  IF (nproc_pool > 1) THEN
    CALL errore('elphel2_shuffle', 'only one proc per pool in shuffle mode', 1)
  ENDIF
  !
  ! find the bounds of k-dependent arrays in the parallel case in each pool
  CALL fkbounds(nkstot, lower_bnd, upper_bnd)
  !
  ! SP: Bound for band parallelism
  CALL fkbounds_bnd(nbndep, lower_band, upper_band)
  !
  IF (okvan) THEN
  ALLOCATE(aux3(npwx * npol, lower_band:upper_band), STAT = ierr)
  IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error allocating aux3', 1)
  ENDIF
  IF (nc_all) THEN
    nc_batch=4
    CALL get_environment_variable('EPW_SINGLE_FFT_BATCH',nc_env,STATUS=nc_status)
    IF (nc_status==0 .AND. LEN_TRIM(nc_env)>0) THEN
      READ(nc_env,*,IOSTAT=nc_status) nc_batch
      IF (nc_status/=0 .OR. nc_batch<1 .OR. nc_batch>32) CALL errore('epc_nc_all','Invalid FFT batch',1)
    ENDIF
    IF (dffts%lpara) CALL errore('epc_nc_all','Requires serial FFT per pool',1)
    nc_batch=MIN(nc_batch,upper_band-lower_band+1)
    nc_mode_batch=4
    CALL get_environment_variable('EPW_SINGLE_MODE_BATCH',nc_env,STATUS=nc_status)
    IF (nc_status==0 .AND. LEN_TRIM(nc_env)>0) THEN
      READ(nc_env,*,IOSTAT=nc_status) nc_mode_batch
      IF (nc_status/=0 .OR. nc_mode_batch<1 .OR. nc_mode_batch>npe) &
        CALL errore('epc_mode_batch','Invalid mode batch',1)
    ENDIF
    nc_mode_batch=MIN(nc_mode_batch,npe)
    ALLOCATE(dvpsi(npwx*npol,nc_batch*nc_mode_batch),STAT=ierr)
  ELSE
  ALLOCATE(dvpsi(npwx * npol, lower_band:upper_band), STAT = ierr)
  ENDIF
  IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error allocating dvpsi', 1)
  IF (ALLOCATED(aux3)) aux3(:, :) = czero
  dvpsi(:, :) = czero
  !
  ! setup for k+q folding
  !
  IF (nc_all) THEN
    nc_lower=lower_band
    nc_upper=upper_band
    nc_batch=MIN(nc_batch,nc_upper-nc_lower+1)
    nc_potential=>dvscfins
    ALLOCATE(nc_patterns(nmodes,npe), &
             nc_buffer(dffts%nnr*npol*nc_batch),nc_workspace(dffts%nnr*npol*nc_batch*nc_mode_batch), &
             nc_overlap(nbndep,nc_batch*nc_mode_batch))
    nc_wave(1:dffts%nnr,1:npol,1:nc_batch)=>nc_buffer
    IF (timerev) THEN
      nc_patterns=u
    ELSE
      nc_patterns=CONJG(u)
    ENDIF
  ENDIF

  CALL kpointdivision(ik0)
  !
  CALL readkmap(nkstot)
  !
  ! close all sequential files in order to re-open them as direct access
  ! close all .wfc files in order to prepare shuffled read
  !
  CLOSE(iuwfc, STATUS = 'keep')
  ! never remove this barrier
  CALL mp_barrier(inter_pool_comm)
  !
  IF (.NOT.ALLOCATED(igk_k_all)) THEN
    OPEN(NEWUNIT=gindex_unit,FILE='epc_single_gindex.bin',STATUS='old', &
         ACCESS='stream',FORM='unformatted',ACTION='read',IOSTAT=ierr)
    IF (ierr/=0) CALL errore('epc_gindex','Cannot read G index table',1)
    READ(gindex_unit,IOSTAT=ierr) gindex_header
    IF (ierr/=0) CALL errore('epc_gindex','Cannot read G index header',1)
    IF (ANY(gindex_header/=(/20261217,1,npwx,nkstot/))) &
      CALL errore('epc_gindex','G index dimensions differ',1)
    INQUIRE(UNIT=gindex_unit,SIZE=gindex_bytes)
    IF (gindex_bytes/=16_int64+4_int64*npwx*nkstot) &
      CALL errore('epc_gindex','Truncated G index table',1)
  ENDIF
  ALLOCATE(etq(nbnd, nks), STAT = ierr)
  IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error allocating etq', 1)
  DO ik = 1, opt_max_k
    IF (direct_coverage(ik)==0) CYCLE
    checkpoint_ok=.FALSE.
    IF (nc_all .AND. checkpoint_enabled) THEN
      CALL checkpoint_read(checkpoint_ok)
      IF (checkpoint_ok) THEN
        WRITE(*,'(a,i8,a,i8)') 'EPC_SINGLE_CHECKPOINT_REUSED pool=',my_pool_id,' local_k=',ik
        GOTO 800
      ENDIF
    ENDIF
    !
    etq(:, :) = zero
    elphmat(:, :, :) = czero
    IF (lsda) THEN
      current_spin = isk_loc(ik)
    ENDIF
    !DBSP
    !b = zero
    !c = zero
    !d = zero
    !
    ! find index, and possibly pool, of k+q
    ! the index nkq (nkq_abs) takes into account the even/odd ordering
    ! of the nscf calc
    ! we also redefine the ikq points and the corresponding energies
    ! (we need to make sure that xk(:,ikq) is really k+q for the KB projectors
    ! below and also that the eigenvalues are taken correctly in ephwann)
    !
    CALL ktokpmq(xk_loc(:, ik), xq, +1, ipool, nkq, nkq_abs)
    !
    !   we define xkq(:,ik) and etq(:,ik) for the current xq
    !
    xkq(:, ik) = xk_all(:, nkq_abs)
    etq(:, ik) = et_all(:, nkq_abs)
    !
    ipooltmp = my_pool_id + 1
    !
    ! in serial execution ipool is not used in the called subroutines,
    ! in parallel ipooltmp is for k and ipool is for k+q
    !
    ! read unperturbed wavefunctions psi(k) and psi(k+q)
    !
    CALL cpu_time(opt_time0)
    IF (window_read) THEN
      CALL read_window(ipooltmp,ik,evc)
      IF (ipool==ipooltmp .AND. nkq==ik) THEN
        evq=evc
      ELSE
        CALL read_window(ipool,nkq,evq)
      ENDIF
    ELSE
      CALL readwfc(ipooltmp,ik,evc)
      CALL readwfc(ipool,nkq,evq)
    ENDIF
    CALL cpu_time(opt_time1)
    opt_times(1)=opt_times(1)+opt_time1-opt_time0
    !
    ! --------------------------------------------------
    !  Calculate SO(3) in cartesian from s_axis_to_cart
    !  then calculate SU(2) transformation matrix from
    !  find_u.
    ! --------------------------------------------------
    aux4(:, :) = czero
    aux5(:, :) = czero
    s_cart(:, :) = zero
    su2_no_dagger(:, :) = czero
    su2(:, :) = czero
    CALL s_crystocart(s(:,:,isym), s_cart, at, bg)
    CALL find_u(s_cart, su2_no_dagger)
    su2 = TRANSPOSE(CONJG(su2_no_dagger))
    !
    ! Now we define the igk and igkq from the global igk_k_all
    !
    npw  = ngk_all(ik + lower_bnd - 1)
    npwq = ngk_all(nkq_abs)
    !
    ALLOCATE(igk(npw), STAT = ierr)
    IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error allocating igk', 1)
    ALLOCATE(igkq(npwq), STAT = ierr)
    IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error allocating igkq', 1)
    !
    IF (ALLOCATED(igk_k_all)) THEN
      igk = igk_k_all(1:npw, ik + lower_bnd - 1)
      igkq = igk_k_all(1:npwq, nkq_abs)
    ELSE
      gindex_position=17_int64+4_int64*npwx*(ik+lower_bnd-2)
      READ(gindex_unit,POS=gindex_position,IOSTAT=ierr) igk
      IF (ierr/=0) CALL errore('epc_gindex','Cannot read k column',1)
      gindex_position=17_int64+4_int64*npwx*(nkq_abs-1)
      READ(gindex_unit,POS=gindex_position,IOSTAT=ierr) igkq
      IF (ierr/=0) CALL errore('epc_gindex','Cannot read k+q column',1)
    ENDIF
    !
    IF (nks > 1 .AND. MAXVAL(igkq(1:npwq)) > ngxx) THEN
      CALL errore('elphel2_shuffle', 'ngxx too small', 1)
    ENDIF
    !
    !
    !------------------------------------------------------------
    ! Rotate evc --> axu5 and evq --> aux4 by SU2^{dagger}
    !------------------------------------------------------------
    IF (noncolin) THEN
      DO ibnd = ibndstart, ibndend
        DO ig = 1, npw
          aux5(ig, ibnd) = su2(1, 1) * evc(ig, ibnd) + su2(1, 2) * evc(ig + npwx, ibnd)
          aux5(ig + npwx, ibnd) = su2(2, 1) * evc(ig, ibnd) + su2(2, 2) * evc(ig + npwx, ibnd)
        ENDDO
        DO ig = 1, npwq
          aux4(ig, ibnd) = su2(1, 1) * evq(ig, ibnd) + su2(1, 2) * evq(ig + npwx, ibnd)
          aux4(ig + npwx, ibnd) = su2(2, 1) * evq(ig, ibnd) + su2(2, 2) * evq(ig + npwx, ibnd)
        ENDDO
      ENDDO
    ELSE
      aux5 = evc
      aux4 = evq
    ENDIF
    !
    ! ----------------------------------------------------------------
    ! Set the gauge for the eigenstates: unitary transform and phases
    ! ----------------------------------------------------------------
    !
    ! With this option, different compilers and different machines
    ! should always give the same wavefunctions.
    !
!    CALL ktokpmq(xk_loc(:, ik),  zero_vect, +1, ipool, nkk, nkk_abs)
!    CALL ktokpmq(xkq(:, ik), zero_vect, +1, ipool, nkk, nkq_abs)
    !
!    umat(:, :, ik)  = umat_all(:, :, nkk_abs)
!    umatq(:, :, ik) = umat_all(:, :, nkq_abs)
    !
    ! the k-vector needed for the KB projectors
    xkqtmp = xkq(:, ik)
    !
    ! --------------------------------------------------
    !   Fourier translation of the G-sphere igkq
    ! --------------------------------------------------
    !
    !  Translate by G_0 the G-sphere where evq is defined,
    !  none of the G-points are lost.
    !
    IF (ANY( ABS(g0vec_all_r(:, shift(ik + ik0))) > eps8 )) THEN
      DO ig = 1, npwq
        imap = ng0vec * (igkq(ig) - 1) + shift(ik + ik0)
        igkq_tmp(ig) = gmap(imap)
        !  the old matrix version...
        !  igkq_tmp(ig) = gmap( igkq(ig), shift(ik+ik0) )
      ENDDO
      igkq = igkq_tmp
    ENDIF
    !
    !  find k+q from k+q+G_0
    !  (this is needed in the calculation of the KB terms
    !  for nonlocal pseudos)
    !
    xkqtmp = xkq(:, ik) - g0vec_all_r(:, shift(ik + ik0))
    !
    ! ---------------------------------------------------------------------
    ! phase factor arising from fractional traslations
    ! ---------------------------------------------------------------------
    !
    !  u_{k+q+G_0} carries an additional factor e^{i G_0 v}
    !
    IF (ANY( ABS(ft(:, isym)) > eps8 )) THEN
      CALL fractrasl(npw,  igk,  aux5, eigv, cone)
      CALL fractrasl(npwq, igkq, aux4, eigv, cone)
    ENDIF
    !
    ! ---------------------------------------------------------------------
    ! wave function rotation to generate matrix elements for the star of q
    ! ---------------------------------------------------------------------
    !
    ! ps. don't use npwx instead of npw, npwq since the unused elements
    ! may be large and blow up gmapsym (personal experience)
    !
    IF (isym /= 1) THEN
       igk(1:npw) = gmapsym(igk(1:npw))
       igkq(1:npwq) = gmapsym(igkq(1:npwq))
    ENDIF
    !
    ! In dvqpsi_us_only3 we need becp1 and alphap for the rotated wfs.
    ! The other quantities (deeq and qq) do not depend on the wfs, in
    ! particular in the KB case (not ultrasoft), the deeq's are the
    ! unscreened coefficients, and the qq's are zero.
    !
    ! For the KB part, remember dV_NL[q_0] ~ |S^-1(k)+q_0> <S^-1(k)|
    ! the total momentum transfer must be q_0 and the rotation
    ! tranforms k+Sq_0 into S^-1(k)+q_0, k into S^-1(k)
    ! [see Eqs. (A9),(A14) Baroni et al. RMP]
    !
    ! Since in QE a normal rotation s is defined as S^-1 we have here
    ! sxk = S(k).
    !
    CALL rotate_cart(xk_loc(:, ik), s(:, :, isym), sxk)
    !
    ! here we generate vkb on the igk() set and for k ...
    CALL init_us_2(npw, igk, sxk, vkb)
    !
    ! ... and we recompute the becp terms with the wfs (rotated through igk)
    !
    CALL calbec(npw, vkb, aux5, becp1(MIN(ik,SIZE(becp1))))
    !
    ! we also recompute the derivative of the becp terms with the (rotated) wfs
    !
    DO ipol = 1, 3
      aux2 = czero
      DO ibnd = ibndstart, ibndend
        DO ig = 1, npw
          aux2(ig, ibnd) = aux5(ig,ibnd) * tpiba * ci * (sxk(ipol) + g(ipol,igk(ig)))
        END DO
        IF (noncolin) THEN
          DO ig = 1, npw
            aux2(ig + npwx, ibnd) = aux5(ig + npwx, ibnd) * tpiba * ci * (sxk(ipol) + g(ipol, igk(ig)))
          ENDDO
        ENDIF
      ENDDO
      CALL calbec(npw, vkb, aux2, alphap(ipol,MIN(ik,SIZE(alphap,2))))
    ENDDO
    !
    ! now we generate vkb on the igkq() set because dvpsi is needed on that set
    ! we need S(k)+q_0 in the KB projector: total momentum transfer must be q_0
    !
    xkqtmp = sxk + xq0
    CALL init_us_2(npwq, igkq, xkqtmp, vkb)
    !
    ! --------------------------------------------------
    !   Calculation of the matrix element
    ! --------------------------------------------------
    !
    IF (nc_all) THEN
      DO nc_first=nc_lower,nc_upper,nc_batch
        nc_count=MIN(nc_batch,nc_upper-nc_first+1)
        lower_band=nc_first
        upper_band=nc_first+nc_count-1
        CALL cpu_time(opt_time0)
        nc_buffer=czero
        DO nc_j=1,nc_count
          ibnd=nc_first+nc_j-1
          DO nc_spin=1,npol
            DO ig=1,npw
              nc_wave(dffts%nl(igk(ig)),nc_spin,nc_j)= &
                aux5((nc_spin-1)*npwx+ig,ibnd+ibndstart-1)
            ENDDO
          ENDDO
        ENDDO
        ! This inverse FFT is shared by every phonon pattern at this k.
        CALL invfft('Wave',nc_buffer,dffts,howmany=npol*nc_count)
        CALL cpu_time(opt_time1)
        opt_times(2)=opt_times(2)+opt_time1-opt_time0
        DO nc_mode_first=1,npe,nc_mode_batch
          nc_modes=MIN(nc_mode_batch,npe-nc_mode_first+1)
          nc_columns=nc_count*nc_modes
          CALL cpu_time(opt_time0)
          CALL epc_nc_apply_multi(nc_mode_first,nc_modes,nc_potential,nc_buffer,nc_count,nc_workspace,igkq,npwq)
          CALL cpu_time(opt_time1)
          opt_times(2)=opt_times(2)+opt_time1-opt_time0
          CALL cpu_time(opt_time0)
          CALL ZGEMM('C','N',nbndep,nc_columns,npwq,cone, &
                     aux4(1,ibndstart),npwx*npol,dvpsi,npwx*npol,czero,nc_overlap,nbndep)
          IF (noncolin) THEN
            CALL ZGEMM('C','N',nbndep,nc_columns,npwq,cone, &
                       aux4(npwx+1,ibndstart),npwx*npol,dvpsi(npwx+1,1),npwx*npol,cone,nc_overlap,nbndep)
          ENDIF
          DO nc_mode=1,nc_modes
            elphmat(:,nc_first:nc_first+nc_count-1,nc_mode_first+nc_mode-1)= &
              nc_overlap(:,(nc_mode-1)*nc_count+1:nc_mode*nc_count)
          ENDDO
          CALL cpu_time(opt_time1)
          opt_times(4)=opt_times(4)+opt_time1-opt_time0
          opt_calls=opt_calls+nc_modes
          opt_npwmax=MAX(opt_npwmax,npwq)
        ENDDO
      ENDDO
      lower_band=nc_lower
      upper_band=nc_upper
      CALL cpu_time(opt_time0)
      CALL epc_nc_contract(ik,u,timerev,xkqtmp,igkq,npwq,aux4,elphmat,npe)
      CALL cpu_time(opt_time1)
      opt_times(2)=opt_times(2)+opt_time1-opt_time0
      IF (checkpoint_enabled) CALL checkpoint_write()
    ELSE
    DO ipert = 1, npe
      !
      !  recalculate dvbare_q*psi_k
      !  the call to dvqpsi_us3 differs from the old one to dvqpsi_us
      !  only the xkqtmp passed.
      !
      !  we have to use the first q in the star in the dvqpsi_us3 call below (xq0)
      !
      CALL cpu_time(opt_time0)
      mode = imode0 + ipert
      IF (.NOT. okvan) THEN
        IF (timerev) THEN
          CALL dvqpsi_us3(ik, CONJG(u(:,mode)), .FALSE., xkqtmp, xq0, igk, igkq, npw, npwq, &
                          aux5, CONJG(dvscfins(:,:,ipert)))
        ELSE
          CALL dvqpsi_us3(ik, u(:,mode), .FALSE., xkqtmp, xq0, igk, igkq, npw, npwq, &
                          aux5, dvscfins(:,:,ipert))
        ENDIF
      ELSE
      IF (timerev) THEN
        CALL dvqpsi_us3(ik, CONJG(u(:, mode)), .FALSE., xkqtmp, xq0, igk, igkq, npw, npwq, aux5)
      ELSE
        CALL dvqpsi_us3(ik, u(:, mode), .FALSE., xkqtmp, xq0, igk, igkq, npw, npwq, aux5)
      ENDIF
      ENDIF
      !DBSP
      ! b = b+SUM((REAL(REAL(dvpsi(:, :))))**2)+SUM((REAL(AIMAG(dvpsi(:, :))))**2)
      !
      !  calculate dvscf_q*psi_k
      !
      CALL cpu_time(opt_time1)
      opt_times(2)=opt_times(2)+opt_time1-opt_time0
      CALL cpu_time(opt_time0)
      CALL start_clock('dvscf_q*psi_k')
      !
      IF (okvan) THEN
      aux3 = czero
      DO ibnd = lower_band, upper_band
        CALL invfft_wave(npw, igk, aux5(:,ibnd + ibndstart - 1), aux1)
        IF (timerev) THEN
          CALL apply_dpot(dffts%nnr, aux1, CONJG(dvscfins(:, :, ipert)), current_spin)
        ELSE
          CALL apply_dpot(dffts%nnr, aux1, dvscfins(:, :, ipert), current_spin)
        ENDIF
        CALL fwfft_wave(npwq, igkq, aux3(:, ibnd), aux1)
      ENDDO
      dvpsi = dvpsi + aux3
      !
      !DBSP
      !c = c+SUM((REAL(REAL(dvpsi(:, :))))**2)+SUM((REAL(AIMAG(dvpsi(:, :))))**2)
      !
      ENDIF
      CALL adddvscf2(ipert, ik)
      CALL cpu_time(opt_time1)
      opt_times(3)=opt_times(3)+opt_time1-opt_time0
      CALL cpu_time(opt_time0)
      ! DBPS
      !d = c+SUM((REAL(REAL(dvpsi(:, :))))**2)+SUM((REAL(AIMAG(dvpsi(:, :))))**2)
      !
      ! calculate elphmat(j,i)=<psi_{k+q,j}|dvscf_q*psi_{k,i}> for this pertur
      !
      !
      ! All <psi_j|dV|psi_i> at once: same conjugation, active npwq,
      ! band offset, spinor stride and local-column bounds as the ZDOTC loops.
      CALL ZGEMM('C','N', nbndep, upper_band-lower_band+1, npwq, cone, &
                 aux4(1,ibndstart), npwx*npol, dvpsi(1,lower_band), npwx*npol, &
                 czero, elphmat(1,lower_band,ipert), nbndep)
      IF (noncolin) THEN
        CALL ZGEMM('C','N', nbndep, upper_band-lower_band+1, npwq, cone, &
                   aux4(npwx+1,ibndstart), npwx*npol, dvpsi(npwx+1,lower_band), npwx*npol, &
                   cone, elphmat(1,lower_band,ipert), nbndep)
      ENDIF
      CALL cpu_time(opt_time1)
      opt_times(4)=opt_times(4)+opt_time1-opt_time0
      opt_calls=opt_calls+1
      opt_npwmax=MAX(opt_npwmax,npwq)
    ENDDO
    !
    ENDIF
800 CONTINUE
    CALL mp_sum(elphmat, intra_pool_comm)
    CALL mp_sum(elphmat, inter_image_comm)
    !
!DBSP
!     IF (ik==2) THEN
!       write(*,*)'SUM dvpsi b ', b
!       write(*,*)'SUM dvpsi c ', c
!       write(*,*)'SUM dvpsi d ', d
!       write(*,*)'elphmat(:, :, :)**2', SUM((REAL(REAL(elphmat(:, :, :))))**2)+SUM((REAL(AIMAG(elphmat(:, :, :))))**2)
!     ENDIF
!END
    !! 02/2020
    !! The part below is commented since umat and umatq originating from umat_all in setphases_wrap
    !! are identity matrices.
    !
    !  Rotate elphmat with the gauge matrices (this should be equivalent
    !  to calculate elphmat with the truely rotated eigenstates)
    !
!    DO ipert = 1, npe
!      !
!      ! the two zgemm call perform the following ops:
!      !  elphmat = umat(k+q)^\dagger * [ elphmat * umat(k) ]
!      !
!      CALL ZGEMM('n', 'n', nbnd, nbnd, nbnd, cone, elphmat(:, :, ipert), &
!                 nbnd, umat(:, :, ik), nbnd, czero, eptmp, nbnd)
!      CALL ZGEMM('c', 'n', nbnd, nbnd, nbnd, cone, umatq(:, :, ik), &
!                 nbnd, eptmp, nbnd, czero, elphmat(:, :, ipert), nbnd)
!      !
!    ENDDO
    !
    !  save eph matrix elements into el_ph_mat
    !
    IF (nc_all) THEN
      CALL ZGEMM('N','T',nbndep*nbndep,nmodes,npe,cone,elphmat, &
                 nbndep*nbndep,nc_patterns,nmodes,czero, &
                 epmatq(1,1,ik,1,iq_cart),nbndep*nbndep*nks)
    ELSE
    DO ipert = 1, npe
      DO jbnd = 1, nbndep
        DO ibnd = 1, nbndep
          el_ph_mat(ibnd, jbnd, ik, ipert) = elphmat(ibnd, jbnd, ipert)
        ENDDO
      ENDDO
    ENDDO
    !
    ENDIF
    IF (.NOT.checkpoint_ok .AND. my_pool_id==0 .AND. &
        (ik==1 .OR. MOD(ik,20)==0 .OR. ik==opt_max_k)) THEN
      WRITE(stdout,'(5x,a,i4,a,i4,a,i4,a,i4,a,4f12.3)') &
        'Kernel progress: irr mode offset ',imode0,' npe ',npe,' local k ',ik,' / ',opt_max_k, &
        ' CPU read/bare/FFT/overlap(s): ',opt_times(1:4)
      FLUSH(stdout)
    ENDIF
    IF (ALLOCATED(igk)) THEN
    DEALLOCATE(igk, STAT = ierr)
    IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error deallocating igk', 1)
    ENDIF
    IF (ALLOCATED(igkq)) THEN
    DEALLOCATE(igkq, STAT = ierr)
    IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error deallocating igkq', 1)
    ENDIF
    !
  ENDDO ! ik
  CALL cpu_time(opt_total1)
  opt_times(5)=opt_total1-opt_total0
  WRITE(opt_name,'(a,i5.5,a)') 'kernel_profile.p',my_pool_id,'.csv'
  OPEN(NEWUNIT=opt_unit,FILE=TRIM(opt_name),POSITION='append',STATUS='unknown',ACTION='write')
  WRITE(opt_unit,'(7(i12,","),4(f18.6,","),f18.6)') &
    my_pool_id,imode0,npe,opt_max_k,nbndep,opt_npwmax,opt_calls,opt_times
  CLOSE(opt_unit)
  !
  !  restore original configuration of files
  !
  IF (.NOT.ALLOCATED(igk_k_all)) CLOSE(gindex_unit)
  IF (window_read) THEN
    DO nc_mode=1,SIZE(window_units)
      IF (window_units(nc_mode)/=0) CLOSE(window_units(nc_mode))
    ENDDO
    DEALLOCATE(window_units)
    WRITE(*,'(a,i8,a,i20)') 'EPC_SINGLE_WINDOW_READ_BYTES pool=',my_pool_id,' bytes=',window_bytes
  ENDIF
  CALL diropn(iuwfc, 'wfc', lrwfc, exst)
  ! never remove this barrier - > insures that wfcs are restored to each pool before moving on
  CALL mp_barrier(world_comm)
  !
  IF (nc_all) THEN
    NULLIFY(nc_wave)
    NULLIFY(nc_potential)
    DEALLOCATE(nc_patterns,nc_buffer,nc_workspace,nc_overlap)
  ENDIF
  DEALLOCATE(elphmat, STAT = ierr)
  IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error deallocating elphmat', 1)
  IF (ALLOCATED(aux1)) THEN
  DEALLOCATE(aux1, STAT = ierr)
  IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error deallocating aux1', 1)
  ENDIF
  DEALLOCATE(aux2, STAT = ierr)
  IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error deallocating aux2', 1)
  IF (ALLOCATED(aux3)) THEN
  DEALLOCATE(aux3, STAT = ierr)
  IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error deallocating aux3', 1)
  ENDIF
  DEALLOCATE(dvpsi, STAT = ierr)
  IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error deallocating dvpsi', 1)
  DEALLOCATE(etq, STAT = ierr)
  IF (ierr /= 0) CALL errore('elphel2_shuffle', 'Error deallocating etq', 1)
  !
  !------------------------------------------------------------

CONTAINS

  SUBROUTINE direct_k_mask(mask)
    INTEGER, INTENT(out) :: mask(nks)
    CHARACTER(LEN=1024) :: name
    INTEGER :: status, unit, n, j, k, count_found
    REAL(DP), ALLOCATABLE :: requested(:,:)
    REAL(DP) :: crystal_k(3), difference(3)
    mask=1
    CALL get_environment_variable('EPW_DIRECT_K_LIST',name,STATUS=status)
    IF (status/=0 .OR. LEN_TRIM(name)==0) RETURN
    OPEN(NEWUNIT=unit,FILE=TRIM(name),STATUS='old',ACTION='read',IOSTAT=status)
    IF (status/=0) CALL errore('epc_direct_k','Cannot open crystal k list',1)
    READ(unit,*,IOSTAT=status) n
    IF (status/=0 .OR. n<1 .OR. n>nkstot) CALL errore('epc_direct_k','Invalid count',1)
    ALLOCATE(requested(3,n))
    DO j=1,n
      READ(unit,*,IOSTAT=status) requested(:,j)
      IF (status/=0) CALL errore('epc_direct_k','Truncated k list',1)
      DO k=1,j-1
        difference=requested(:,j)-requested(:,k)
        IF (MAXVAL(ABS(difference-ANINT(difference)))<1.d-8) &
          CALL errore('epc_direct_k','Duplicate k point',1)
      ENDDO
    ENDDO
    CLOSE(unit)
    mask=0
    DO k=1,nks
      crystal_k=MATMUL(TRANSPOSE(at),xk_loc(:,k))
      DO j=1,n
        difference=crystal_k-requested(:,j)
        IF (MAXVAL(ABS(difference-ANINT(difference)))<1.d-8) mask(k)=1
      ENDDO
    ENDDO
    count_found=SUM(mask)
    CALL mp_sum(count_found,world_comm)
    IF (count_found/=n) CALL errore('epc_direct_k','k list does not match native grid',1)
    DEALLOCATE(requested)
  END SUBROUTINE direct_k_mask


  SUBROUTINE read_window(ipool,recn,wave)
    USE io_files,ONLY:prefix,tmp_dir
    USE low_lvl,ONLY:set_ndnmbr
    USE mp_global,ONLY:npool,nproc_pool,me_pool
    USE ISO_FORTRAN_ENV,ONLY:file_storage_size
    INTEGER,INTENT(in)::ipool,recn
    COMPLEX(DP),INTENT(out)::wave(npwx*npol,nbnd)
    CHARACTER(LEN=512)::filename
    CHARACTER(LEN=4)::suffix
    INTEGER::real_recl,io_status
    INTEGER(int64)::record_bytes,band_bytes,position,file_bytes,count_bytes
    REAL(DP)::dummy_real
    IF (file_storage_size/=8 .OR. STORAGE_SIZE(czero)/=128) &
      CALL errore('epc_window_read','Requires native byte-addressed complex128 files',1)
    IF (ipool<1 .OR. ipool>npool .OR. recn<1) CALL errore('epc_window_read','Invalid WFC index',1)
    IF (ibndstart<1 .OR. ibndend>nbnd .OR. ibndend-ibndstart+1/=nbndep) &
      CALL errore('epc_window_read','Invalid retained band interval',1)
    IF (window_units(ipool)==0) THEN
      CALL set_ndnmbr(ipool,me_pool,nproc_pool,npool,suffix)
#if defined(__MPI)
      filename=TRIM(tmp_dir)//TRIM(prefix)//'.wfc'//suffix
#else
      filename=TRIM(tmp_dir)//TRIM(prefix)//'.wfc'
#endif
      OPEN(NEWUNIT=window_units(ipool),FILE=TRIM(filename),ACCESS='stream', &
           FORM='unformatted',STATUS='old',ACTION='read',IOSTAT=io_status)
      IF (io_status/=0) CALL errore('epc_window_read','Cannot open immutable WFC cache',1)
    ENDIF
    INQUIRE(IOLENGTH=real_recl) dummy_real
    record_bytes=INT(real_recl,int64)*lrwfc
    band_bytes=16_int64*npwx*npol
    IF (record_bytes<band_bytes*nbnd) CALL errore('epc_window_read','WFC record length is inconsistent',1)
    count_bytes=band_bytes*nbndep
    position=1_int64+record_bytes*(recn-1)+band_bytes*(ibndstart-1)
    INQUIRE(UNIT=window_units(ipool),SIZE=file_bytes)
    IF (position+count_bytes-1>file_bytes) CALL errore('epc_window_read','Truncated WFC record',1)
    IF (ibndstart>1) wave(:,1:ibndstart-1)=czero
    IF (ibndend<nbnd) wave(:,ibndend+1:nbnd)=czero
    READ(window_units(ipool),POS=position,IOSTAT=io_status) wave(:,ibndstart:ibndend)
    IF (io_status/=0) CALL errore('epc_window_read','Cannot read retained WFC bands',1)
    window_bytes=window_bytes+count_bytes
  END SUBROUTINE read_window

  SUBROUTINE checkpoint_name(name)
    CHARACTER(LEN=*),INTENT(out) :: name
    WRITE(name,'(a,a,i5.5,a,i5.5,a,i5.5,a)') TRIM(checkpoint_dir), &
      '/allq',iq_cart,'.p',my_pool_id,'.k',ik,'.bin'
  END SUBROUTINE checkpoint_name

  SUBROUTINE checkpoint_read(ok)
    LOGICAL,INTENT(out) :: ok
    INTEGER :: unit,ios,exit_code,command_status,header(9),footer
    INTEGER :: expected(9)
    CHARACTER(LEN=512) :: name
    CHARACTER(LEN=64) :: identity
    REAL(KIND=DP) :: saved_q(3)
    LOGICAL :: exists
    ok=.FALSE.
    CALL checkpoint_name(name)
    INQUIRE(FILE=TRIM(name)//'.sha256',EXIST=exists)
    IF (.NOT.exists) RETURN
    CALL execute_command_line('sha256sum --check --status '//TRIM(name)//'.sha256', &
                              EXITSTAT=exit_code,CMDSTAT=command_status)
    IF (command_status/=0) CALL errore('epc_checkpoint','sha256sum unavailable',1)
    IF (exit_code/=0) RETURN
    OPEN(NEWUNIT=unit,FILE=TRIM(name),ACCESS='stream',FORM='unformatted', &
         STATUS='old',ACTION='read',IOSTAT=ios)
    IF (ios/=0) RETURN
    READ(unit,IOSTAT=ios) header,identity,saved_q
    expected=(/20261217,nbndep,nks,npe,ik,iq_cart,isym,my_pool_id,MERGE(1,0,timerev)/)
    IF (ios==0) THEN
      IF (ANY(header/=expected) .OR. identity/=checkpoint_id .OR. ANY(saved_q/=xq0)) ios=1
    ENDIF
    IF (ios==0) READ(unit,IOSTAT=ios) elphmat,footer
    CLOSE(unit)
    IF (ios/=0) RETURN
    IF (footer/=20261217) RETURN
    IF (.NOT.ALL(ieee_is_finite(REAL(elphmat,DP)))) RETURN
    IF (.NOT.ALL(ieee_is_finite(AIMAG(elphmat)))) RETURN
    ok=.TRUE.
  END SUBROUTINE checkpoint_read

  SUBROUTINE checkpoint_write()
    INTEGER :: unit,ios,exit_code,command_status
    INTEGER :: header(9)
    CHARACTER(LEN=512) :: name
    CALL checkpoint_name(name)
    header=(/20261217,nbndep,nks,npe,ik,iq_cart,isym,my_pool_id,MERGE(1,0,timerev)/)
    OPEN(NEWUNIT=unit,FILE=TRIM(name)//'.tmp',ACCESS='stream',FORM='unformatted', &
         STATUS='replace',ACTION='write',IOSTAT=ios)
    IF (ios/=0) CALL errore('epc_checkpoint','Cannot open checkpoint; directory must exist',1)
    WRITE(unit,IOSTAT=ios) header,checkpoint_id,xq0,elphmat,20261217
    FLUSH(unit)
    CLOSE(unit)
    IF (ios/=0) CALL errore('epc_checkpoint','Cannot write checkpoint',1)
    ! A kill between data and checksum publication yields a missing/mismatched
    ! checksum and a safe recomputation. Never accept a partially written file.
    CALL execute_command_line('mv -f -- '//TRIM(name)//'.tmp '//TRIM(name), &
                              EXITSTAT=exit_code,CMDSTAT=command_status)
    IF (command_status/=0 .OR. exit_code/=0) CALL errore('epc_checkpoint','Publish data failed',1)
    CALL execute_command_line('sha256sum -- '//TRIM(name)//' > '//TRIM(name)//'.sha256.tmp', &
                              EXITSTAT=exit_code,CMDSTAT=command_status)
    IF (command_status/=0 .OR. exit_code/=0) CALL errore('epc_checkpoint','Hash data failed',1)
    CALL execute_command_line('mv -f -- '//TRIM(name)//'.sha256.tmp '//TRIM(name)//'.sha256', &
                              EXITSTAT=exit_code,CMDSTAT=command_status)
    IF (command_status/=0 .OR. exit_code/=0) CALL errore('epc_checkpoint','Publish checksum failed',1)
  END SUBROUTINE checkpoint_write

  END SUBROUTINE elphel2_shuffle
  !------------------------------------------------------------
