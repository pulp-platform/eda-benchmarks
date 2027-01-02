#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Archive a target's executables and accompanying license material for CI."""
import argparse
import hashlib
from pathlib import Path
import shutil
import tarfile
import tempfile

parser = argparse.ArgumentParser()
parser.add_argument('package', type=Path)
parser.add_argument('target')
parser.add_argument('--source', default='rtl',
                    choices=('rtl', 'yosys', 'syn', 'aig-map/aig-opt/yosys-aig', 'aig-map/aig-opt/syn-aig'))
parser.add_argument('package_archive', type=Path)
parser.add_argument('output', type=Path)
args = parser.parse_args()
package = args.package.resolve()
licenses = Path(__file__).resolve().with_name('simulator-licenses')
family, variant = args.target.split('.')
variant_dir = package / family / 'variants' / variant
if args.source == 'rtl':
    build = variant_dir / 'build/verilator'
else:
    build = variant_dir / 'asap7/build/verilator-netlist' / args.source
executables = sorted(p for p in build.glob('*/V*') if p.is_file() and p.stat().st_mode & 0o111)
if not executables:
    parser.error(f'No simulator executables found in {build}')

host_libraries = (
    'Dynamically linked glibc (including libm) and its use are covered by\n'
    'LGPL-2.1-or-later; see LICENSE.LGPL-2.1.\n'
    'Source: https://www.gnu.org/software/libc/\n')
host_licenses = ['LICENSE.LGPL-2.1']
if family in ('ara', 'ibex', 'mempool'):
    host_libraries += (
        'Dynamically linked elfutils libelf and its use are covered here by\n'
        'LGPL-3.0-or-later.\n'
        'Source: https://sourceware.org/elfutils/\n')
elif family == 'cvfpu':
    host_libraries += (
        'Dynamically linked GNU MPFR and GNU MP (GMP), and their use, are\n'
        'covered here by LGPL-3.0-or-later.\n'
        'Sources: https://www.mpfr.org/ and https://gmplib.org/\n')
if family in ('ara', 'ibex', 'mempool', 'cvfpu'):
    host_libraries += 'See LICENSE.LGPL-3.0 and LICENSE.GPL-3.0.\n'
    host_licenses += ['LICENSE.LGPL-3.0', 'LICENSE.GPL-3.0']
host_libraries += 'Shared libraries are supplied by the host system.\n'

with tempfile.TemporaryDirectory() as temporary:
    metadata = Path(temporary)
    with args.package_archive.open('rb') as stream:
        digest = hashlib.file_digest(stream, 'sha256').hexdigest()
    (metadata / 'package.sha256').write_text(digest + '\n')
    (metadata / 'README.txt').write_text(
        f'Prebuilt simulators for {args.target}.\n'
        'Embedded Verilator runtime: see LICENSE.Artistic-2.0.\n'
        'Component licenses and notices retain their package-relative paths.\n\n'
        + host_libraries)
    for notice in ('LICENSE.IEEE-1800', 'LICENSE.Artistic-2.0'):
        shutil.copyfile(licenses / 'verilator' / notice, metadata / notice)
    for notice in host_licenses:
        shutil.copyfile(licenses / 'host-libraries' / notice, metadata / notice)
    if family == 'ibex':
        notices = licenses / 'spike-aadf648'
        shutil.copytree(notices, metadata / 'spike')
    with tarfile.open(args.output, 'w:gz', dereference=True) as archive:
        for path in executables:
            archive.add(path, arcname=str(path.relative_to(package)), recursive=False)
        for path in sorted((package / family).rglob('*')):
            if path.is_file() and (path.name.upper().startswith(('LICENSE', 'NOTICE', 'COPYING', 'COPYRIGHT', 'README.LICENSE'))
                                   or 'LICENSES' in path.parts):
                archive.add(path, arcname=str(path.relative_to(package)), recursive=False)
        for path in package.glob('LICENSE*'):
            if path.is_file():
                archive.add(path, arcname=path.name, recursive=False)
        archive.add(metadata, arcname='ci-simulator')
