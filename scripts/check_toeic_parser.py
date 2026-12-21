"""Run existing pure DOCX parser tests without database fixtures or pytest.

This checks parsing/validation only; it does not prove database rollback.
Run from any directory: python3 scripts/check_toeic_parser.py
"""

import runpy
import sys
import unittest
from pathlib import Path


def main() -> int:
    root = Path(__file__).resolve().parents[1]
    sys.path.insert(0, str(root / "backend"))
    cases = runpy.run_path(
        str(root / "backend/tests/services/test_docx_parser.py")
    )
    suite = unittest.TestSuite(
        unittest.FunctionTestCase(case, description=name)
        for name, case in cases.items()
        if name.startswith("test_") and callable(case)
    )
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    return 0 if result.wasSuccessful() else 1


if __name__ == "__main__":
    raise SystemExit(main())
