import json,sys
from pathlib import Path
import pytest
from qe_ddm.workflow import run_stage,plan


def test_changed_upstream_file_rejects_resume(tmp_path):
    script=tmp_path/'worker.py';script.write_text("from pathlib import Path\nPath('artifact').write_text('a')\n")
    c={'_directory':str(tmp_path),'commands':{'relax':{'argv':[sys.executable,'worker.py'],'outputs':['artifact']},'scf':{'argv':[sys.executable,'worker.py'],'outputs':['artifact']}}}
    assert run_stage(c,'relax')['status']=='COMPLETE'
    (tmp_path/'artifact').write_text('changed')
    with pytest.raises(ValueError,match='output changed'):run_stage(c,'scf')


def test_failed_scientific_gate_is_not_complete(tmp_path):
    state=tmp_path/'.workflow';state.mkdir()
    for name in ['fine_epc']:(state/(name+'.json')).write_text(json.dumps({'status':'COMPLETE','outputs':{}}))
    script=tmp_path/'worker.py';script.write_text("from pathlib import Path\nPath('gate.json').write_text('{\"status\":\"FAILED\"}')\n")
    c={'_directory':str(tmp_path),'commands':{'fine_g_check':{'argv':[sys.executable,'worker.py'],'outputs':['gate.json'],'gate':'gate.json'}}}
    with pytest.raises(ValueError,match='gate has not passed'):run_stage(c,'fine_g_check')
    assert json.loads((state/'fine_g_check.json').read_text())['status']=='FAILED'


def test_ph_is_independent_of_nscf():
    entries={r['stage']:r for r in plan({})}
    assert entries['ph_init']['needs']==['scf']
    assert entries['nscf']['needs']==['scf']
