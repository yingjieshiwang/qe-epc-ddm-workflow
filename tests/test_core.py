import numpy as np
from qe_ddm.core import build_kernel,reference_kernel,IDENTITY,TRIPLET,parity_maps
from qe_ddm.cli import demo
from qe_ddm.symmetry import operations,character


def test_complex_kernel_and_projections():
    rng=np.random.default_rng(7281)
    g=rng.normal(size=(5,5,2,2,4))+1j*rng.normal(size=(5,5,2,2,4))
    weights=np.repeat(rng.uniform(.1,1,(5,1)),2,axis=1)
    full,s,t=build_kernel(g,weights,2)
    expected=reference_kernel(g,weights)
    np.testing.assert_allclose(full,expected,rtol=1e-13,atol=1e-13)
    qs=np.kron(np.eye(5),IDENTITY.reshape(4,1))
    qt=np.kron(np.eye(5),TRIPLET.reshape(3,4).T)
    np.testing.assert_allclose(s,qs.conj().T@full@qs,rtol=1e-13,atol=1e-13)
    np.testing.assert_allclose(t,qt.conj().T@full@qt,rtol=1e-13,atol=1e-13)


def test_scalar_identity_regression():
    g=np.zeros((1,1,2,2,3),complex)
    g[0,0,:,:,0]=[[0,1],[1,0]];g[0,0,:,:,1]=[[0,-1j],[1j,0]];g[0,0,:,:,2]=[[1,0],[0,-1]]
    _,s,_=build_kernel(g,np.ones((1,2)))
    np.testing.assert_allclose(s,[[-6]])


def test_half_bz_has_no_odd_trim():
    p=np.array([0,2,1,3]);even,odd=parity_maps(p)
    assert even.shape==(4,3) and odd.shape==(4,1)
    np.testing.assert_allclose(odd[[0,3]],0)
    np.testing.assert_allclose(odd[p],-odd)


def test_character_tables():
    for group,names in [('D4h',['A1','A2','B1','B2','E']),('Oh',['A1','A2','E','T1','T2'])]:
        ops=operations(group);labels=[s+p for p in ['g','u'] for s in names]
        chars=np.array([[character(g,l,group) for g in ops] for l in labels])
        np.testing.assert_allclose(chars@chars.T/len(ops),np.eye(10))


def test_demo_is_physical_but_not_material(tmp_path):
    r=demo(tmp_path,2)
    assert r['status']=='DEMONSTRATION_ONLY' and r['material_quality_certified'] is False
    assert r['channels']['singlet']['spacegroup']['irreps']=={'A1g':1}
    for channel in r['channels'].values():
        assert channel['spacegroup']['closure']<1e-10
        assert all(max(c.values())<1e-10 for c in channel['components'])
