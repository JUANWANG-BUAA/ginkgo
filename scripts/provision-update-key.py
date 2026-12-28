#!/usr/bin/env python3
"""One-time, explicit enrollment. Never print, commit, or persist the signing private key."""
import argparse
import json
from pathlib import Path
import subprocess

REPOSITORY = "JUANWANG-BUAA/ginkgo"
NAME = "GINKGO_UPDATE_SIGNING_KEY"
PUBLIC = Path(__file__).resolve().parents[1] / "rust/crates/ginkgo_upstream/src/codecs/update-public.pem"


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--enroll", action="store_true", help="Create the GitHub Actions secret and pin its public key")
    args = cli.parse_args()
    if not args.enroll:
        cli.error("No changes made. Enrollment requires --enroll.")
    if PUBLIC.exists() and PUBLIC.read_bytes().strip():
        raise SystemExit("An update public key already exists. Refusing to rotate it.")
    existing = json.loads(subprocess.check_output(
        ["gh", "secret", "list", "--repo", REPOSITORY, "--json", "name"]))
    if any(row["name"] == NAME for row in existing):
        raise SystemExit("The Actions secret exists. Refusing to overwrite it.")
    private = subprocess.check_output(["openssl", "genrsa", "3072"], stderr=subprocess.DEVNULL)
    public = subprocess.check_output(["openssl", "rsa", "-pubout"], input=private, stderr=subprocess.DEVNULL)
    if not public.startswith(b"-----BEGIN PUBLIC KEY-----"):
        raise SystemExit("Unable to export the signing public key.")
    candidate = PUBLIC.with_suffix(".pending")
    with candidate.open("xb") as output:
        output.write(public)
    # If the remote operation is interrupted, preserve the candidate public
    # key. Never automatically overwrite a potentially successful enrollment.
    subprocess.run(["gh", "secret", "set", NAME, "--repo", REPOSITORY], input=private, check=True)
    candidate.replace(PUBLIC)
    print("Enrolled the update key. Include the public key in the next build.")


if __name__ == "__main__":
    main()
