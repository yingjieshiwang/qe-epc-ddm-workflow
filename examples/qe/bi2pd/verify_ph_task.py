from pathlib import Path
import re,sys
text=Path(sys.argv[1]).read_text(errors='replace')
if re.search(r'Error in routine|MPI_ABORT|BAD TERMINATION|segmentation fault',text,re.I):raise SystemExit('FAILED: PH/MPI error')
if 'Convergence has been achieved' not in text:raise SystemExit('FAILED: missing response convergence')
if 'JOB DONE.' not in text:raise SystemExit('FAILED: missing completion footer')
print('Process-level PH checks passed. Full mode/dvscf/symmetry validation is still required.')
