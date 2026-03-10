import unittest

from utils.template_manager import TemplateManager


class TemplateManagerTests(unittest.TestCase):
    def test_returns_raw_object_for_full_placeholder(self) -> None:
        tm = TemplateManager("plans")
        resolved = tm.resolve_template(
            "{loader.result.result.selected_blobs}",
            {},
            {
                "loader": {
                    "result": {
                        "result": {
                            "selected_blobs": ["a.txt", "b.txt"],
                        }
                    }
                }
            },
        )

        self.assertEqual(["a.txt", "b.txt"], resolved)


if __name__ == "__main__":
    unittest.main()
