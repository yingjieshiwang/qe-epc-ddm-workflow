"""Explicit stage plans, hash-bound checkpoints and opt-in local execution."""
from pathlib import Path
import hashlib,json,os,subprocess,time

STAGES = {
 'relax':[], 'scf':['relax'], 'bands':['scf'], 'nscf':['scf'],
 'wannier':['nscf'], 'wannsymm':['wannier'], 'electron_check':['wannsymm','bands'],
 'ph_init':['scf'], 'ph_irreps':['ph_init'], 'ph_merge':['ph_irreps'],
 'phonon_check':['ph_merge'], 'coarse_epc':['electron_check','phonon_check'],
 'coarse_g_check':['coarse_epc'], 'fine_pilot':['coarse_g_check'],
 'fine_epc':['fine_pilot'], 'fine_g_check':['fine_epc'],
 'ddm':['fine_g_check'], 'physical_check':['ddm'], 'irreps':['physical_check']}


def sha(path):
    h=hashlib.sha256()
    with Path(path).open('rb') as f:
        for b in iter(lambda:f.read(8*1024**2),b''):h.update(b)
    return h.hexdigest()


def save(path,data):
    path=Path(path);path.parent.mkdir(exist_ok=True,parents=True)
    temp=path.with_name(path.name+'.tmp')
    temp.write_text(json.dumps(data,indent=2,ensure_ascii=False),encoding='utf-8')
    temp.replace(path)


def read_config(path):
    p=Path(path).resolve()
    data=json.loads(p.read_text(encoding='utf-8'))
    data['_directory']=str(p.parent)
    return data


def plan(config):
    commands=config.get('commands',{})
    return [{'stage':stage,'needs':deps,'configured':stage in commands,
             'command':commands.get(stage,{}).get('argv')} for stage,deps in STAGES.items()]


def run_stage(config,name):
    """A process exit alone never changes a scientific gate to PASSED."""
    if name not in STAGES:raise ValueError('Unknown stage')
    job=config.get('commands',{}).get(name)
    if not job:raise ValueError(f'Configure commands.{name}; see docs/11-hpc.md')
    root=Path(config['_directory'])
    states=root/'.workflow'
    for dep in STAGES[name]:
        p=states/(dep+'.json')
        if not p.exists():raise ValueError(f'Upstream stage not complete: {dep}')
        old=json.loads(p.read_text(encoding='utf-8'))
        if old.get('status')!='COMPLETE':raise ValueError(f'Upstream stage failed: {dep}')
        for path,digest in old.get('outputs',{}).items():
            if sha(path)!=digest:raise ValueError(f'Upstream output changed: {path}')
    inputs={str((root/p).resolve()):sha(root/p) for p in job.get('inputs',[])}
    argv=[os.path.expandvars(v) for v in job['argv']]
    if any('$' in v for v in argv):raise ValueError('An executable/environment variable is unset')
    identity=hashlib.sha256(json.dumps({'argv':argv,'inputs':inputs},sort_keys=True).encode()).hexdigest()
    target=states/(name+'.json')
    if target.exists():
        old=json.loads(target.read_text(encoding='utf-8'))
        if old.get('status')=='COMPLETE' and old.get('identity')==identity:
            if all(Path(p).exists() and sha(p)==h for p,h in old['outputs'].items()):return old
        raise ValueError('Previous attempt exists; archive it before an explicit rerun')
    cwd=(root/job.get('cwd','.')).resolve();cwd.mkdir(parents=True,exist_ok=True)
    state={'stage':name,'status':'RUNNING','identity':identity,'argv':argv,'inputs':inputs,'started':time.time()}
    save(target,state)
    try:
        with (cwd/(name+'.log')).open('xb') as log:
            p=subprocess.run(argv,cwd=cwd,stdout=log,stderr=subprocess.STDOUT,check=True)
        outputs={str((root/a).resolve()):sha(root/a) for a in job.get('outputs',[])}
        if not outputs:raise ValueError('Declare expected outputs; zero-exit alone is insufficient')
        gate=job.get('gate')
        if name.endswith('_check') or name in ['fine_pilot','irreps']:
            if not gate:raise ValueError('A scientific check requires an explicit gate JSON file')
            report=json.loads((root/gate).read_text(encoding='utf-8'))
            if report.get('status')!='PASSED':raise ValueError('Scientific gate has not passed')
            state['gate_sha256']=sha(root/gate)
        state.update(status='COMPLETE',outputs=outputs,completed=time.time())
    except BaseException as exc:
        state.update(status='FAILED',error=repr(exc));save(target,state);raise
    save(target,state)
    return state
