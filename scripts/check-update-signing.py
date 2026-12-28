#!/usr/bin/env python3
"""Offline release-signing round trip with throwaway keys, never production credentials."""
import base64
import hashlib
import os
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
os.chdir(ROOT)
with tempfile.TemporaryDirectory() as temp:
    work = Path(temp)
    codecs = work / 'rust/crates/ginkgo_upstream/src/codecs'
    codecs.mkdir(parents=True)
    (work / 'scripts').mkdir()
    (work / 'flutter').mkdir()
    (work / 'flutter/pubspec.yaml').write_text('version: 0.1.0-beta.18+28\n')
    (work / 'scripts/sign-update.py').write_bytes(Path('scripts/sign-update.py').read_bytes())
    public = codecs / 'update-public.pem'
    private = subprocess.check_output(['openssl', 'genrsa', '3072'], stderr=subprocess.DEVNULL)
    public.write_bytes(subprocess.check_output(['openssl', 'rsa', '-pubout'], input=private, stderr=subprocess.DEVNULL))
    notes = work / 'notes.md'
    notes.write_text('- Synthetic update\n')
    for kind, suffixes in [('desktop', ['windows-x64.zip', 'windows-x64-setup.exe', 'macos-universal.dmg']),
                           ('android', ['android-arm64.apk'])]:
        for suffix in suffixes:
            (work / ('Ginkgo-0.1.0-beta.18-' + suffix)).write_bytes(b'abc')
        cmd = ['python3', 'scripts/sign-update.py', kind, '.', 'notes.md', 'signed.md']
        env = dict(os.environ, GINKGO_UPDATE_SIGNING_KEY=private.decode('ascii'))
        subprocess.run(cmd, cwd=work, env=env, check=True, stdout=subprocess.DEVNULL)
        body = (work / 'signed.md').read_text()
        proofs = re.findall(r'^<!-- ginkgo-v1 (\S+) (\S+) -->$', body, re.M)
        assert len(proofs) == len(suffixes)
        for name, proof in proofs:
            signature = work / 'signature.bin'
            signature.write_bytes(base64.b64decode(proof, validate=True))
            for size in (3, 4):
                data = f"Ginkgo-Update-v1\n{name}\n{size}\n{hashlib.sha256(b'abc').hexdigest()}\n"
                result = subprocess.run(['openssl', 'dgst', '-sha256', '-verify', str(public),
                                         '-signature', str(signature)], input=data.encode(),
                                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                assert (result.returncode == 0) == (size == 3)
        unsigned = dict(os.environ)
        unsigned.pop('GINKGO_UPDATE_SIGNING_KEY', None)
        assert subprocess.run(cmd, cwd=work, env=unsigned, stderr=subprocess.DEVNULL).returncode != 0
print('Verified 4 update signatures, tampering and missing-key rejection')
