import unittest

from utils.script_text_parser import parse_slide_documents


class ParseSlideDocumentsTests(unittest.TestCase):
    def test_parses_slides_and_generates_ids(self) -> None:
        raw_text = """
=== slide_01.png ===
고객님 안녕하세요. 암보험 상담을 도와드리겠습니다.

=== slide_02.png ===
보험개발원 통계 기준으로 설명드리겠습니다.
"""
        documents = parse_slide_documents(
            "documents/processing/speech/text/sample.txt",
            raw_text,
        )

        self.assertEqual(2, len(documents))
        self.assertTrue(documents[0].chunk_id.startswith("doc_"))
        self.assertTrue(documents[0].chunk_id.endswith("_slide_01"))
        self.assertEqual(1, documents[0].slide_number)
        self.assertEqual("sample/slide_01.png", documents[0].source_file)
        self.assertIn("암", documents[0].product_category)
        self.assertEqual("팩트형", documents[1].tone_style)

    def test_uses_fallback_slide_number_when_missing_digits(self) -> None:
        raw_text = """
=== intro ===
충분한 길이의 첫 번째 슬라이드 본문입니다.

=== summary ===
충분한 길이의 두 번째 슬라이드 본문입니다.
"""
        documents = parse_slide_documents(
            "documents/processing/speech/text/demo.txt",
            raw_text,
        )

        self.assertEqual(1, documents[0].slide_number)
        self.assertEqual(2, documents[1].slide_number)
        self.assertTrue(documents[0].chunk_id.endswith("_slide_01"))
        self.assertTrue(documents[1].chunk_id.endswith("_slide_02"))

    def test_skips_short_slides(self) -> None:
        raw_text = """
=== slide_01.png ===
짧음

=== slide_02.png ===
이 슬라이드는 길이가 충분해서 문서로 남아야 합니다.
"""
        documents = parse_slide_documents(
            "documents/processing/speech/text/demo.txt",
            raw_text,
        )

        self.assertEqual(1, len(documents))
        self.assertTrue(documents[0].chunk_id.endswith("_slide_02"))

    def test_uses_fallback_for_timestamp_style_filenames(self) -> None:
        raw_text = """
=== 스크린샷 2026-02-05 08.56.43.png ===
첫 번째 슬라이드 본문은 길이가 충분합니다.

=== 스크린샷 2026-02-05 08.58.01.png ===
두 번째 슬라이드 본문도 길이가 충분합니다.
"""
        documents = parse_slide_documents(
            "processing/speech/text/화법1.txt",
            raw_text,
        )

        self.assertEqual(1, documents[0].slide_number)
        self.assertEqual(2, documents[1].slide_number)


if __name__ == "__main__":
    unittest.main()
