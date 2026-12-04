import os
from pathlib import Path
import subprocess
import sys

from pyosys import libyosys

assert libyosys.Design() is not None

if "EXPECTED_PYTHON" in os.environ:
    assert sys.version.split()[0] == os.environ["EXPECTED_PYTHON"]
else:
    env = dict(os.environ, EXPECTED_PYTHON=sys.version.split()[0])
    subprocess.run(["yosys", "-Q", "-y", str(Path(__file__).resolve())], env=env, check=True)
    result = subprocess.run(["yosys-smtbmc", "--help"], check=True, capture_output=True, text=True)
    assert "--presat" in result.stdout and "<yosys_smt2_output>" in result.stdout, result.stdout + result.stderr
    result = subprocess.run(["yosys-witness", "--help"], check=True, capture_output=True, text=True)
    assert "Commands:" in result.stdout, result.stdout + result.stderr
