"""Independent orbital Cooper checks and complete Hermitian eigenspaces."""
import numpy as np


def relative(a,b):
    return float(np.linalg.norm(a-b)/max(np.linalg.norm(a),1e-300))


def time_reverse_rows(frames):
    b = np.asarray(frames)
    if b.shape[-1]%2:
        raise ValueError('Orbitals must use the documented adjacent spin ordering')
    out = np.empty_like(b)
    out[...,::2] = b[...,1::2].conj()
    out[...,1::2] = -b[...,::2].conj()
    return out


def orbital_fermi_residual(gap,frames,inverse):
    """Use orbital F(k)+F(-k)^T, independently of a band-label parity test."""
    numerator = denominator = 0.
    for start in range(0,len(frames),32):
        ids = np.arange(start,min(start+32,len(frames)))
        b = frames[ids]
        bp = frames[inverse[ids]]
        f = b.swapaxes(-1,-2) @ gap[ids].swapaxes(-1,-2) @ time_reverse_rows(b)
        fp = bp.swapaxes(-1,-2) @ gap[inverse[ids]].swapaxes(-1,-2) @ time_reverse_rows(bp)
        numerator += float(np.sum(np.abs(f+fp.swapaxes(-1,-2))**2))
        denominator += float(np.sum(np.abs(f)**2))
    return float(np.sqrt(numerator/max(denominator,1e-300)))


def hermitian_space(gaps,tolerance=1e-4):
    """Rank is the complete complex cluster dimension, not a Gram-Schmidt cutoff."""
    m,n = gaps.shape[:2]
    adjoint = gaps.conj().swapaxes(-1,-2)
    c = np.concatenate([(gaps+adjoint)/2,(gaps-adjoint)/(2j)])
    x = np.stack([c[:,:,0,0].real,c[:,:,1,1].real,np.sqrt(2)*c[:,:,0,1].real,
                  np.sqrt(2)*c[:,:,0,1].imag],axis=-1).reshape(2*m,-1)
    _,s,v = np.linalg.svd(x,full_matrices=False)
    z = v[:m].reshape(m,n,4)
    h = np.zeros((m,n,2,2),complex)
    h[:,:,0,0] = z[:,:,0];h[:,:,1,1] = z[:,:,1]
    h[:,:,0,1] = (z[:,:,2]+1j*z[:,:,3])/np.sqrt(2)
    h[:,:,1,0] = h[:,:,0,1].conj()
    q = h.reshape(m,-1).T
    original = gaps.reshape(m,-1).T
    error = relative(original,q@(q.conj().T@original))
    tail = float(s[m]/s[0]) if len(s)>m else 0.
    if max(error,tail)>tolerance:
        raise ValueError(f'Incomplete/nonnumerical Hermitian eigenspace: reconstruction={error}, tail={tail}')
    return h,{'reconstruction':error,'discarded_singular_ratio':tail,'dimension':m}


def review_component(d,value,full,frames,p,channel):
    v = d.ravel()
    equation = float(np.linalg.norm(full@v-value*v)/max(abs(value)*np.linalg.norm(v),1e-300))
    parity = relative(d,d[p] if channel=='singlet' else -d[p])
    fermi = orbital_fermi_residual(d,frames,p)
    record = {'full_equation':equation,'orbital_Fermi':fermi,'parity':parity}
    if max(record.values())>1e-3:
        raise ValueError(f'Failed physical component: {record}')
    return record
