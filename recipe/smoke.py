import os
import sys

from pyosys import libyosys

assert sys.version.split()[0] == os.environ["EXPECTED_PYTHON"]
assert libyosys.Design() is not None
