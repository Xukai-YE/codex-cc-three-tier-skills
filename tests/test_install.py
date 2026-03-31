import pathlib
import sys
import unittest


ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

import install  # type: ignore  # noqa: E402


class InstallHelpersTests(unittest.TestCase):
    def test_upsert_marked_block_adds_block_once(self):
        original = "# Existing Heading\n"
        block = "hello\nworld"

        once = install.upsert_marked_block(original, block)
        twice = install.upsert_marked_block(once, block)

        self.assertEqual(once, twice)
        self.assertIn(install.MARKER_BEGIN, once)
        self.assertIn("hello\nworld", once)

    def test_remove_marked_block_restores_surrounding_text(self):
        wrapped = (
            "before\n\n"
            + install.MARKER_BEGIN
            + "\nbody\n"
            + install.MARKER_END
            + "\n\nafter\n"
        )

        cleaned = install.remove_marked_block(wrapped)

        self.assertEqual(cleaned, "before\n\nafter\n")

    def test_repo_contains_expected_skill_directories(self):
        for name in install.skill_names():
            path = ROOT / "skills" / name
            self.assertTrue(path.exists(), str(path))


if __name__ == "__main__":
    unittest.main()
