"""Portable implementation of the corrected density-form pairing kernel.

G uses the existing author adapter's (initial, final, initial pseudospin,
final pseudospin, mode) convention and already includes its frequency factor.
These are equations, not an import of an upstream cal_delta class. The
identity scalar and traceless projections are performed explicitly.
"""
import numpy as np
from numba import njit, prange, set_num_threads
from scipy.linalg import eig
from scipy.sparse.linalg import eigs

IDENTITY = np.eye(2, dtype=complex) / np.sqrt(2)
TRIPLET = np.array([[[0., -1.], [0., 0.]], [[1., 0.], [0., -1.]], [[0., 0.], [1., 0.]]], complex)
TRIPLET[1] /= np.sqrt(2)
J = np.array([[0., 1.], [-1., 0.]])


@njit(parallel=True, cache=True, fastmath=False)
def _full_kernel(g, weight):
    n, _, _, _, modes = g.shape
    matrix = np.zeros((4*n, 4*n), dtype=np.complex128)
    for i in prange(n):
        for j in range(n):
            for a in range(2):
                for b in range(2):
                    for c in range(2):
                        for d in range(2):
                            total = 0.j
                            for nu in range(modes):
                                total += g[i,j,a,c,nu] * g[i,j,b,d,nu].conjugate()
                            matrix[4*i+2*a+b,4*j+2*c+d] = -2*weight[j,c]*total
    return matrix


def reference_kernel(g, weights):
    """Independent NumPy contraction for numerical regression, not production I/O."""
    blocks = -2*np.einsum('ijacv,ijbdv->ijabcd', g, g.conj(), optimize=True)
    blocks *= np.asarray(weights)[None,:,None,None,:,None]
    return blocks.transpose(0,2,3,1,4,5).reshape(4*len(g),4*len(g))


def build_kernel(g, weights, threads=1):
    g = np.asarray(g)
    weights = np.asarray(weights, float)
    n = len(g)
    if g.ndim != 5 or g.shape[:4] != (n,n,2,2) or weights.shape != (n,2):
        raise ValueError('Expected G[N,N,2,2,modes] and weights[N,2]')
    if not np.isfinite(g).all() or not np.isfinite(weights).all():
        raise ValueError('Nonfinite g/weights; inspect units, negative modes and export')
    if np.max(np.abs(weights[:,0]-weights[:,1])) > 1e-10:
        raise ValueError('Average the two Kramers weights consistently upstream')
    set_num_threads(threads)
    full = _full_kernel(np.ascontiguousarray(g),weights)
    block = full.reshape(n,4,n,4)
    qs = IDENTITY.ravel()
    qt = TRIPLET.reshape(3,4).T
    scalar = np.einsum('a,iajb,b->ij',qs.conj(),block,qs,optimize=True)
    triplet = np.einsum('ap,iajb,bq->ipjq',qt.conj(),block,qt,optimize=True).reshape(3*n,3*n)
    return full,scalar,triplet


def parity_maps(inverse_nodes):
    p = np.asarray(inverse_nodes,int)
    n = len(p)
    if sorted(p.tolist()) != list(range(n)) or not np.array_equal(p[p],np.arange(n)):
        raise ValueError('inverse_nodes must be an involutive node permutation')
    left = np.flatnonzero(np.arange(n)<p)
    fixed = np.flatnonzero(np.arange(n)==p)
    even = np.zeros((n,len(left)+len(fixed)))
    odd = np.zeros((n,len(left)))
    col = np.arange(len(left))
    even[left,col] = even[p[left],col] = 1/np.sqrt(2)
    odd[left,col] = 1/np.sqrt(2)
    odd[p[left],col] = -1/np.sqrt(2)
    even[fixed,len(left)+np.arange(len(fixed))] = 1
    return even,odd


def eigensystem(matrix, count=36):
    """Right eigenvectors of the original, generally nonsymmetric weighted kernel."""
    n = len(matrix)
    if n == 0:
        return np.zeros(0,complex),np.zeros((0,0),complex)
    if n <= 16:
        values,vectors = eig(matrix,check_finite=False)
    else:
        count = min(count,n-2)
        values,vectors = eigs(matrix,k=count,which='SR',tol=1e-10,
                              ncv=min(n,max(6*count+1,96)),maxiter=40000,
                              v0=np.random.default_rng(61031+n).normal(size=n))
    order = np.argsort(values.real)
    return values[order],vectors[:,order]


class OptimizedDDM:
    """Small compatibility interface for our existing material adapters."""
    threads = 1

    def CalVkk(self,Lk,Libnd,g,weights,nmode):
        if Libnd != 2 or np.asarray(g).shape != (Lk,Lk,2,2,nmode):
            raise ValueError('The canonical adapter requires two pseudospins per joint node')
        return build_kernel(g,weights,self.threads)

    def CalEigen(self,matrix,NE):
        return eigensystem(matrix,NE)
