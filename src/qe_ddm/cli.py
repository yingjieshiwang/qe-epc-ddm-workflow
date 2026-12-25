from pathlib import Path
import argparse,json,shutil
import numpy as np
from .core import build_kernel,parity_maps,eigensystem,IDENTITY,TRIPLET,J
from .physical import hermitian_space,review_component
from .symmetry import operations,toy_actions,decompose
from .workflow import read_config,plan,run_stage,save


def solve_input(source,output,threads=1,demonstration=False):
    with np.load(source,allow_pickle=False) as data:
        g=data['G_author_input'];weights=data['weights'];p=data['inverse_nodes'];frames=data['node_frames']
        factor=float(data['DOS_normalization_factor'])
    if factor<=0 or not np.isfinite(factor):raise ValueError('Nonpositive/invalid DOS normalization')
    full,s,t=build_kernel(g,weights,threads)
    even,odd=parity_maps(p);qt=np.kron(odd,np.eye(3))
    cases=[('singlet',even.T@s@even,even),('triplet',qt.T@t@qt,qt)]
    result={'status':'DEMONSTRATION_ONLY' if demonstration else 'PAIRING_NUMERICS_ONLY',
            'material_quality_certified':False,'all_intergroup_scattering_retained':True,
            'nodes':len(p),'DOS_normalization_factor':factor,'channels':{}}
    gaps_out={}
    for name,matrix,lift in cases:
        values,vectors=eigensystem(matrix)
        if len(values)==0:continue
        leading=values[0]
        ids=np.flatnonzero(np.abs(values-leading)<max(abs(leading)*1e-5,1e-7))
        if len(ids)==len(values) and len(values)<len(matrix):raise ValueError('Request more eigenpairs to complete the leading cluster')
        vectors=lift@vectors[:,ids]
        gaps=np.einsum('nk,ab->knab',vectors,IDENTITY) if name=='singlet' else np.einsum('nak,aij->knij',vectors.reshape(len(p),3,-1),TRIPLET)
        h,svd=hermitian_space(gaps)
        checks=[review_component(d,leading,full,frames,p,name) for d in h]
        result['channels'][name]={'lambda':float(-leading.real*factor),'multiplicity':len(ids),'components':checks,'Hermitian_cluster':svd}
        gaps_out[name]=h
    if 'triplet' in result['channels'] and 'singlet' in result['channels']:
        result['triplet_to_singlet_ratio']=result['channels']['triplet']['lambda']/result['channels']['singlet']['lambda']
    output=Path(output);output.mkdir(parents=True,exist_ok=True)
    np.savez(output/'kernels.npz',full=full,singlet=s,triplet=t)
    np.savez(output/'leading_gap_subspaces.npz',**gaps_out)
    save(output/'result.json',result)
    return result,gaps_out


def demo(output,threads=1):
    output=Path(output);output.mkdir(parents=True,exist_ok=True)
    theta=np.arange(8)*2*np.pi/8
    points=np.column_stack([np.cos(theta),np.sin(theta),np.zeros(8)])
    amplitude=1+.3*np.cos(theta[:,None]-theta[None,:])
    g=amplitude[:,:,None,None,None]*np.eye(2)[None,None,:,:,None]
    p=(np.arange(8)+4)%8
    weights=np.full((8,2),1/8)
    frames=np.tile(np.eye(2,dtype=complex),(8,1,1))
    np.savez(output/'toy_input.npz',G_author_input=g.astype(complex),weights=weights,inverse_nodes=p,node_frames=frames,DOS_normalization_factor=1.)
    result,gaps=solve_input(output/'toy_input.npz',output,threads,True)
    rotations=operations('D4h');actions=toy_actions(points,rotations)
    result['group']='D4h'
    for name,h in gaps.items():result['channels'][name]['spacegroup']=decompose(h,actions,rotations,'D4h')
    result['interpretation']='Analytic spin-only toy; no QE calculation or material Tc/strength is implied.'
    save(output/'result.json',result)
    return result


def main():
    ap=argparse.ArgumentParser(description='QE → EPC → corrected DDM tools; start with docs/00-start-here.md')
    sub=ap.add_subparsers(dest='command',required=True)
    d=sub.add_parser('demo',help='Run a small analytic example, no QE or cluster needed')
    d.add_argument('--output',default='runs/toy');d.add_argument('--threads',type=int,default=1)
    s=sub.add_parser('solve',help='Solve an already canonicalized input NPZ; does not certify upstream material quality')
    s.add_argument('input');s.add_argument('--output',required=True);s.add_argument('--threads',type=int,default=1)
    p=sub.add_parser('plan',help='Show the real SCF/NSCF/DFPT dependency graph');p.add_argument('config')
    r=sub.add_parser('run',help='Execute one configured stage, hash outputs and check its declared gate')
    r.add_argument('config');r.add_argument('--stage',required=True)
    d=sub.add_parser('doctor',help='Check Python and configured executable paths without launching DFT');d.add_argument('config',nargs='?')
    args=ap.parse_args()
    if args.command=='demo':value=demo(args.output,args.threads)
    elif args.command=='solve':value=solve_input(args.input,args.output,args.threads)[0]
    elif args.command=='plan':value=plan(read_config(args.config))
    elif args.command=='run':value=run_stage(read_config(args.config),args.stage)
    else:
        import importlib.metadata,os
        value={'python_dependencies':{name:importlib.metadata.version(name) for name in ['numpy','scipy','numba']}}
        if args.config:
            cfg=read_config(args.config);value['executables']={name:shutil.which(os.path.expandvars(exe)) is not None for name,exe in cfg.get('tools',{}).items()}
    print(json.dumps(value,ensure_ascii=False,indent=2))


if __name__=='__main__':main()
