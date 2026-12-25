"""Complete-cluster character analysis. Sewing/actions must come from actual frames."""
import itertools
import numpy as np
from scipy.spatial.transform import Rotation


def operations(group):
    out=[]
    if group=='D4h':
        for swap in [False,True]:
            for sx,sy,sz in itertools.product([-1,1],repeat=3):
                out.append(np.array([[0,sx,0],[sy,0,0],[0,0,sz]]) if swap else np.diag([sx,sy,sz]))
    elif group=='Oh':
        for perm in itertools.permutations(range(3)):
            for signs in itertools.product([-1,1],repeat=3):
                out.append(np.eye(3,dtype=int)[:,perm]*np.array(signs))
    else:
        raise ValueError('Current character tables support D4h and Oh')
    return out


def character(g,label,group):
    r = round(np.linalg.det(g))*g
    if group=='D4h':
        c = 0 if np.array_equal(r,np.eye(3)) else (1 if np.trace(r[:2,:2])==0 else 2) if r[2,2]==1 else (3 if r[0,1]==0 else 4)
        table={'A1':[1,1,1,1,1],'A2':[1,1,1,-1,-1],'B1':[1,-1,1,1,-1],'B2':[1,-1,1,-1,1],'E':[2,0,-2,0,0]}
    else:
        trace=np.trace(r)
        c=0 if trace==3 else 1 if trace==0 else 3 if trace==1 else (2 if np.count_nonzero(r-np.diag(np.diag(r)))==0 else 4)
        table={'A1':[1,1,1,1,1],'A2':[1,1,1,-1,-1],'E':[2,-1,2,0,0],'T1':[3,0,-1,1,-1],'T2':[3,0,-1,-1,1]}
    return table[label[:-1]][c]*(1 if label[-1]=='g' or np.linalg.det(g)>0 else -1)


def decompose(gaps,actions,rotations,group):
    q=gaps.reshape(len(gaps),-1).T
    q=np.linalg.qr(q)[0]
    characters=[];closures=[]
    for action in actions:
        moved=action@q
        rep=q.conj().T@moved
        characters.append(np.trace(rep))
        closures.append(float(np.linalg.norm(moved-q@rep)/max(np.linalg.norm(moved),1e-300)))
    if max(closures)>1e-4:
        raise ValueError(f'Incomplete symmetry subspace: closure {max(closures)}')
    labels=[x+p for p in ['g','u'] for x in (['A1','A2','B1','B2','E'] if group=='D4h' else ['A1','A2','E','T1','T2'])]
    mult={label:sum(character(g,label,group)*ch for g,ch in zip(rotations,characters))/len(rotations) for label in labels}
    if max(abs(z-round(z.real)) for z in mult.values())>1e-3:
        raise ValueError('Noninteger irrep multiplicities; inspect full degenerate cluster/actions')
    return {'irreps':{k:int(round(v.real)) for k,v in mult.items() if v.real>.5},'closure':max(closures)}


def toy_actions(points,rotations):
    """Only the documented spin-only toy; production must provide actual sewings."""
    n=len(points);actions=[]
    for g in rotations:
        x,y,z,w=Rotation.from_matrix(round(np.linalg.det(g))*g).as_quat()
        u=np.array([[w-1j*z,-y-1j*x],[y-1j*x,w+1j*z]])
        matrix=np.zeros((4*n,4*n),complex)
        for i,p in enumerate(points):
            j=np.argmin(np.linalg.norm(points-(g@p),axis=1))
            if np.linalg.norm(points[j]-g@p)>1e-8:raise ValueError('Toy points not group closed')
            matrix[4*j:4*j+4,4*i:4*i+4]=np.kron(u.conj(),u)
        actions.append(matrix)
    return actions
