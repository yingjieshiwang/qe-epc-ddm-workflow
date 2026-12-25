"""Count outer/frozen states at every k from a Wannier90 .eig file."""
import argparse,json
import numpy as np

def main():
    ap=argparse.ArgumentParser();ap.add_argument('eig');ap.add_argument('--num-wann',type=int,required=True)
    ap.add_argument('--outer',nargs=2,type=float,required=True);ap.add_argument('--frozen',nargs=2,type=float,required=True)
    ap.add_argument('--fermi',type=float,default=0.,help='Subtract this absolute EF before comparing windows')
    args=ap.parse_args();data=np.loadtxt(args.eig,ndmin=2)
    if data.shape[1]!=3:raise ValueError('Expected band, k index, energy')
    if len(np.unique(data[:,:2],axis=0))!=len(data):raise ValueError('Duplicate band/k records')
    if args.outer[0]>args.frozen[0] or args.outer[1]<args.frozen[1]:raise ValueError('Frozen window must be contained in outer window')
    rows=[]
    for k in np.unique(data[:,1]):
        e=data[data[:,1]==k,2]-args.fermi
        outer=int(np.count_nonzero((e>=args.outer[0])&(e<=args.outer[1])))
        frozen=int(np.count_nonzero((e>=args.frozen[0])&(e<=args.frozen[1])))
        rows.append({'k':int(k),'outer_states':outer,'frozen_states':frozen,'passed':outer>=args.num_wann and frozen<=args.num_wann})
    result={'status':'PASSED' if all(r['passed'] for r in rows) else 'FAILED','num_wann':args.num_wann,'EF_subtracted_eV':args.fermi,'points':rows}
    print(json.dumps(result,indent=2));return 0 if result['status']=='PASSED' else 1

if __name__=='__main__':raise SystemExit(main())
