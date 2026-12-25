"""Bounded-memory gpart validation and native Intel/GNU EPB assembly.

gpart stores unnormalised Cartesian complex matrices in the original Bloch
band gauge. No diagonalization, phase fixing, or frequency division is done.
"""
from pathlib import Path
import hashlib
import json
import math
import os
import struct
from concurrent.futures import ThreadPoolExecutor
import numpy as np

HEADER = struct.Struct('<17i')
MAX_SUBRECORD = 2147483639


class Part:
    def __init__(self, path):
        self.path = Path(path)
        with self.path.open('rb') as f:
            values = HEADER.unpack(f.read(HEADER.size))
            (magic, version, self.qid, self.pool, self.pools, self.nb,
             self.nbe, self.nw, self.nk, self.nm, self.nq, *mesh) = values
            if magic != 20261216 or version != 1:
                raise ValueError('Unknown gpart format')
            self.kmesh = tuple(mesh[:3]); self.qmesh = tuple(mesh[3:])
            dims = [self.pools, self.nb, self.nbe, self.nw, self.nk, self.nm, self.nq, *mesh]
            if any(x < 1 for x in dims) or self.nq != math.prod(self.qmesh):
                raise ValueError('Invalid dimensions')
            if not 1 <= self.qid <= self.nq or not 0 <= self.pool < self.pools:
                raise ValueError('Invalid q/pool index')
            if not self.nw <= self.nbe <= self.nb:
                raise ValueError('Invalid band counts')
            self.lattice = self._array(f, '<f8', (3, 3))
            self.q = self._array(f, '<f8', (3, self.nq))
            self.e = self._array(f, '<f8', (self.nb, self.nk))
            self.dyn = self._array(f, '<c16', (self.nm, self.nm, self.nq))
            if self.nm % 3:
                raise ValueError('Phonon branch count must equal 3*nat')
            self.zstar = self._array(f, '<f8', (3, 3, self.nm // 3))
            self.epsi = self._array(f, '<f8', (3, 3))
            self.data_offset = f.tell()
        self.data_bytes = 16 * self.nbe**2 * self.nk * self.nm
        if self.path.stat().st_size != self.data_offset + self.data_bytes:
            raise ValueError(f'Truncated or trailing matrix data: {path}')
        crystal = self.lattice.T @ self.q
        grid = np.rint(crystal * np.array(self.qmesh)[:, None]).astype(np.int64)
        if np.max(abs(crystal * np.array(self.qmesh)[:, None] - grid)) > 1e-6:
            raise ValueError('q coordinates do not lie on declared mesh')
        reduced = (grid % np.array(self.qmesh)[:, None]).T
        if len(set(map(tuple, reduced))) != self.nq:
            raise ValueError('q grid has duplicated or missing points')
        for a in [self.lattice, self.q, self.e, self.dyn, self.zstar, self.epsi]:
            if not np.isfinite(a).all():
                raise ValueError('Nonfinite metadata')

    @staticmethod
    def _array(f, dtype, shape):
        count = math.prod(shape)
        data = np.fromfile(f, dtype=dtype, count=count)
        if len(data) != count:
            raise ValueError('Truncated gpart metadata')
        return data.reshape(shape, order='F')

    def signature(self):
        return (self.pools, self.nb, self.nbe, self.nw, self.nk, self.nm,
                self.nq, self.kmesh, self.qmesh)


def file_blocks(path, offset, count, chunk=8*1024**2):
    with Path(path).open('rb') as f:
        f.seek(offset)
        while count:
            b = f.read(min(count, chunk))
            if not b:
                raise ValueError('Unexpected EOF while merging matrix data')
            count -= len(b)
            yield b


def native_record(f, blocks, size, max_subrecord=MAX_SUBRECORD):
    """Write a single logical Fortran record, splitting >2 GiB subrecords."""
    if size < 0 or not 0 < max_subrecord <= MAX_SUBRECORD:
        raise ValueError('Invalid record length')
    iterator = iter(blocks)
    pending = memoryview(b'')
    remaining = size
    first = True
    while first or remaining:
        n = min(remaining, max_subrecord)
        more = remaining > n
        f.write(struct.pack('<i', -n if more else n))
        left = n
        while left:
            if not pending:
                pending = memoryview(next(iterator))
                if not pending:
                    continue
            m = min(left, len(pending))
            f.write(pending[:m]); pending = pending[m:]; left -= m
        f.write(struct.pack('<i', n if first else -n))
        remaining -= n
        first = False
    if pending or any(len(b) for b in iterator):
        raise ValueError('Record has more data than declared')


def merge_pool(paths, output, expected_pools=None):
    parts = [Part(p) for p in paths]
    if not parts:
        raise ValueError('No parts')
    a = parts[0]
    if expected_pools is not None and a.pools != expected_pools:
        raise ValueError('Wrong MPI pool layout')
    if len(parts) != a.nq or sorted(p.qid for p in parts) != list(range(1, a.nq+1)):
        raise ValueError('Every full-grid q must occur exactly once')
    for p in parts:
        if p.pool != a.pool or p.signature() != a.signature():
            raise ValueError('Mixed pools, meshes, or dimensions')
        for key in ['lattice', 'q', 'e', 'dyn', 'zstar', 'epsi']:
            if not np.array_equal(getattr(a, key), getattr(p, key)):
                raise ValueError(f'Inconsistent {key} across q workers')
    parts.sort(key=lambda p: p.qid)
    prefix = (struct.pack('<i', a.nq) + a.q.tobytes(order='F') +
              a.e.tobytes(order='F') + a.dyn.tobytes(order='F'))
    suffix = a.zstar.tobytes(order='F') + a.epsi.tobytes(order='F')
    def chunks():
        yield prefix
        for p in parts:
            for b in file_blocks(p.path, p.data_offset, p.data_bytes):
                values = np.frombuffer(b, '<c16')
                if not np.isfinite(values).all():
                    raise ValueError(f'Nonfinite complex g: {p.path}')
                yield b
        yield suffix
    output = Path(output)
    if output.exists():
        raise FileExistsError(output)
    partial = output.with_name(output.name + '.partial')
    try:
        with partial.open('xb') as f:
            native_record(f, chunks(), len(prefix) + sum(p.data_bytes for p in parts) + len(suffix))
            f.flush(); os.fsync(f.fileno())
        partial.replace(output)
    except BaseException:
        if partial.exists():
            partial.unlink()
        raise
    return dict(pool=a.pool, full_q=a.nq, bytes=output.stat().st_size,
                output=str(output), bounded_memory=True)


def merge_all(folder, prefix, output, pools, workers=4):
    folder, output = Path(folder), Path(output)
    output.mkdir(parents=True, exist_ok=True)
    paths_by_pool = []
    references = []
    for pool in range(pools):
        paths = sorted(folder.glob(f'{prefix}.q*.p{pool:05d}.gpart'))
        if not paths:
            raise ValueError('Missing MPI pool')
        paths_by_pool.append(paths)
        references.append(Part(paths[0]))
    a = references[0]
    for p in references:
        if (p.pools, p.nb, p.nbe, p.nw, p.nm, p.nq, p.kmesh, p.qmesh) != (
                a.pools, a.nb, a.nbe, a.nw, a.nm, a.nq, a.kmesh, a.qmesh):
            raise ValueError('Inconsistent metadata across MPI pools')
        for key in ['lattice', 'q', 'dyn', 'zstar', 'epsi']:
            if not np.array_equal(getattr(a, key), getattr(p, key)):
                raise ValueError('Inconsistent '+key+' across MPI pools')
    if sum(p.nk for p in references) != math.prod(a.kmesh):
        raise ValueError('MPI pools do not cover the full electronic k mesh')
    def run(pool):
        return merge_pool(paths_by_pool[pool], output/f'{prefix}.epb{pool+1}', pools)
    with ThreadPoolExecutor(max_workers=min(pools, workers)) as executor:
        return list(executor.map(run, range(pools)))
