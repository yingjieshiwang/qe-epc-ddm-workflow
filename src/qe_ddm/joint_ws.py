"""Metric joint-Wigner-Seitz supports, direct pilots and block FFT interpolation."""
import itertools
import numpy as np
from scipy.fft import ifftn


def grid(mesh):
    return np.array(list(np.ndindex(*mesh)),int)


def nearest_images(aliases,mesh,center,cell,radius=2):
    aliases = np.atleast_2d(aliases)
    mesh = np.asarray(mesh,int)
    shifts = np.array(list(itertools.product(range(-radius,radius+1),repeat=3)))
    vectors = aliases[:,None,:]+mesh*shifts[None,:,:]
    displacement = (vectors-np.broadcast_to(center,aliases.shape)[:,None,:])@np.asarray(cell)
    distance = np.sum(displacement**2,axis=-1)
    keep = np.abs(distance-distance.min(axis=1)[:,None])<1e-8
    source,images = np.nonzero(keep)
    return source,vectors[source,images],1/keep.sum(axis=1)[source]


def joint_support(kmesh,qmesh,cell,left=(0,0,0),right=(0,0,0),atom=(0,0,0),radius=2):
    """Electronic bond first; displaced-atom images centered on that actual bond."""
    er,pr = grid(kmesh),grid(qmesh)
    source_e,images_e,weight_e = nearest_images(er,kmesh,np.asarray(left)-right,cell,radius)
    sources=[];electronic=[];phonon=[];weights=[]
    for source,e,w in zip(source_e,images_e,weight_e):
        center = e/2+(np.asarray(left)+right)/2-atom
        source_p,p,wp = nearest_images(pr,qmesh,center,cell,radius)
        sources.append(source_p*len(er)+source)
        electronic.append(np.broadcast_to(e,p.shape))
        phonon.append(p);weights.append(w*wp)
    support = tuple(np.concatenate(a) for a in [sources,electronic,phonon,weights])
    total = np.bincount(support[0],support[3],minlength=len(er)*len(pr))
    if np.max(np.abs(total-1))>1e-12:
        raise ValueError('Joint-WS alias weights do not sum to one')
    return support


def direct(coefficients,support,k,q):
    source,er,pr,w = support
    phase = w*np.exp(2j*np.pi*(er@k+pr@q))
    flat = coefficients.reshape((-1,)+coefficients.shape[2:])
    return np.tensordot(phase,flat[source],axes=(0,0))


def fft_block(coefficients,support,kfine,qfine,electron_offset=(0,0,0),workers=1):
    """One orbital/site block; callers bound memory by processing blocks separately."""
    source,er,pr,w = support
    mesh = tuple(qfine)+tuple(kfine)
    n = int(np.prod(mesh))
    if n*np.prod(coefficients.shape[2:] or (1,))*16 > 8*1024**3:
        raise ValueError('FFT block exceeds 8 GiB; split orbital/site blocks first')
    destination = np.ravel_multi_index(tuple(np.column_stack([pr%qfine,er%kfine]).T),mesh)
    phase = w*np.exp(2j*np.pi*(er@(np.asarray(electron_offset)/kfine)))
    tail = coefficients.shape[2:]
    block = coefficients.reshape((-1,)+tail)
    cube = np.zeros((n,)+tail,complex)
    np.add.at(cube,destination,block[source]*phase.reshape((-1,)+(1,)*len(tail)))
    return (ifftn(cube.reshape(mesh+tail),axes=tuple(range(6)),workers=workers)*n).reshape(int(np.prod(qfine)),int(np.prod(kfine)),*tail)
