import numpy as np
from qe_ddm.joint_ws import grid,joint_support,direct,fft_block


def test_shifted_fft_matches_analytic_three_center_vertex():
    km=np.array([4,1,1]);qm=np.array([2,1,1]);kf=np.array([7,1,1]);qf=np.array([7,1,1])
    k=grid(km)/km;q=grid(qm)/qm
    values=np.array([1j*(np.sin(2*np.pi*(k[:,0]+p[0]))-np.sin(2*np.pi*k[:,0])) for p in q])
    coeff=np.fft.fftn(values.reshape(tuple(qm)+tuple(km))).reshape(len(q),len(k))/8
    support=joint_support(km,qm,np.eye(3))
    off=np.array([.5,0,0]);actual=fft_block(coeff,support,kf,qf,off)
    kg=(grid(kf)+off)/kf;qg=grid(qf)/qf
    want=np.array([1j*(np.sin(2*np.pi*(kg[:,0]+p[0]))-np.sin(2*np.pi*kg[:,0])) for p in qg])
    np.testing.assert_allclose(actual,want,atol=2e-13)
    np.testing.assert_allclose(direct(coeff,support,kg[2],qg[3]),actual[3,2],atol=2e-13)


def test_fcc_metric_search_bound_is_independently_checked():
    cell=np.array([[0,.5,.5],[.5,0,.5],[.5,.5,0]])
    a=joint_support([2,2,2],[2,2,2],cell,radius=2)
    b=joint_support([2,2,2],[2,2,2],cell,radius=3)
    for x,y in zip(a,b):np.testing.assert_allclose(x,y)
