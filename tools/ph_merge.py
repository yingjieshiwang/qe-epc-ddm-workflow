"""Merge QE direct-access dvscf records by global perturbation number."""
from pathlib import Path
import hashlib,xml.etree.ElementTree as ET

def pattern_inventory(path):
    tree=ET.parse(path)
    for e in tree.iter():e.tag=e.tag.split('}')[-1].upper()
    nq=tree.find('.//NUMBER_IRR_REP');assert nq is not None
    nirr=int(nq.text);representations=[];offset=0
    for ir in range(1,nirr+1):
        rep=tree.find('.//REPRESENTION.'+str(ir));assert rep is not None
        count=int(rep.findtext('NUMBER_OF_PERTURBATIONS'));assert count>0
        representations.append(dict(irrep=ir,perturbations=count,start_mode=offset+1,end_mode=offset+count))
        offset+=count
    return dict(nirr=nirr,nmodes=offset,representations=representations)

def completed_xml(path):
    tree=ET.parse(path)
    flags=[(e.text or '').strip().lower() for e in tree.iter() if e.tag.split('}')[-1].upper()=='DONE_IRR']
    return bool(flags) and all(x in ['true','t','.true.'] for x in flags)

def merge_dvscf(records,nmodes,target):
    target=Path(target);assert not target.exists(),'Refuse overwriting merged dvscf'
    assert records and sorted(m for r in records for m in range(r['start_mode'],r['end_mode']+1))==list(range(1,nmodes+1)),'Missing/duplicate mode coverage'
    sizes=[]
    for record in records:
        size=Path(record['path']).stat().st_size;end=record['end_mode']
        assert size>0 and size%end==0,'QE direct-access record size cannot be inferred'
        sizes.append(size//end)
    assert len(set(sizes))==1 and sizes[0]%16==0,'Inconsistent complex*16 dvscf record sizes'
    block=sizes[0];proof=[]
    with target.open('xb') as out:
        out.truncate(nmodes*block)
        for record in records:
            offset=(record['start_mode']-1)*block;count=(record['end_mode']-record['start_mode']+1)*block
            digest=hashlib.sha256();remaining=count
            with Path(record['path']).open('rb') as src:
                src.seek(offset);out.seek(offset)
                while remaining:
                    raw=src.read(min(8*1024**2,remaining));assert raw,'Truncated irrep payload'
                    out.write(raw);digest.update(raw);remaining-=len(raw)
            proof.append(dict(source=record['path'],start_mode=record['start_mode'],end_mode=record['end_mode'],offset_bytes=offset,length_bytes=count,sha256=digest.hexdigest()))
        out.flush()
    with target.open('rb') as check:
        for row in proof:
            check.seek(row['offset_bytes']);digest=hashlib.sha256();remaining=row['length_bytes']
            while remaining:
                raw=check.read(min(8*1024**2,remaining));assert raw;digest.update(raw);remaining-=len(raw)
            assert digest.hexdigest()==row['sha256'],'Merged dvscf byte-range readback failed'
    return dict(record_bytes=block,nmodes=nmodes,total_bytes=target.stat().st_size,coverage_verified=True,blocks=proof)
