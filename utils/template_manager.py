import os
import re
from pathlib import Path
import yaml
from functools import lru_cache
from typing import Any, Dict


class TemplateManager:
    """
    YAML 플랜을 읽어서 단계별 설정을 가져오고,
    플레이스홀더({key}, {key|basename})를 쉽게 치환해 주는 도우미 클래스입니다.

    사용 예시:
        tm = TemplateManager(plans_dir="plans")
        plan = tm.load_plan("sample", "pdf")
        payload = tm.resolve_template("{file_path}", {"file_path": "file.pdf"}, {})
    """

    PLACEHOLDER_RE = re.compile(r"\{([^}]+)\}")

    def __init__(self, plans_dir: str):
        self.plans_dir = Path(plans_dir)

    @lru_cache(maxsize=None)
    def load_plan(self, category_code: str, fmt: str) -> Dict[str, Any]:
        """
        지정한 카테고리와 포맷(fmt)에 맞는 YAML 플랜을 불러옵니다.
        캐시를 사용해 같은 요청은 빠르게 처리됩니다.

        Args:
            category_code (str): 예) "sample"
            fmt (str): 예) "pdf", "pptx", "png"

        Returns:
            dict: 해당 fmt 설정(없으면 빈 dict)
        """
        path = self.plans_dir / f"{category_code}_orchestrator.yml"
        if not path.exists():
            path = self.plans_dir / f"{category_code}_plan.yml"

        if not path.exists():
            return {}

        full = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
        return full.get(fmt, {})

    @classmethod
    def flatten_results(cls, results: Dict[str, Any]) -> Dict[str, Any]:
        """
        이전 단계 결과를 평탄화하여 dotted key로 변환합니다.
        딕셔너리와 리스트 모두 지원합니다.

        예시:
          results = {
            "loader": {"result": {"csv_blob_path": "a.csv", "meta": {"size": 123}}},
            "chunks": {"result": [{"id": 1, "text": "A"}, {"id": 2, "text": "B"}]}
          }
          flat = {
            "loader.result.csv_blob_path": "a.csv",
            "loader.result.meta.size": 123,
            "chunks.result.0.id": 1,
            "chunks.result.0.text": "A",
            "chunks.result.1.id": 2,
            "chunks.result.1.text": "B",
          }

        Args:
            results (Dict[str, Any]): 단계별 결과(딕셔너리/리스트 혼합) 맵

        Returns:
            Dict[str, Any]: 평탄화된 결과 맵
        """
        flat: Dict[str, Any] = {}

        def _flatten(obj: Any, parent_key: str = ""):
            if isinstance(obj, dict):
                for k, v in obj.items():
                    new_key = f"{parent_key}.{k}" if parent_key else k
                    _flatten(v, new_key)
            elif isinstance(obj, list):
                for idx, item in enumerate(obj):
                    new_key = f"{parent_key}.{idx}" if parent_key else str(idx)
                    _flatten(item, new_key)
            else:
                flat[parent_key] = obj

        _flatten(results)
        return flat

    def resolve_template(
        self, template: Any, context: Dict[str, Any], results: Dict[str, Dict[str, Any]]
    ) -> Any:
        """
        템플릿 문자열의 {key} 또는 {key|basename}를 context와 결과로 치환합니다.

        Args:
            template: 치환할 값 (문자열이 아니면 그대로 반환)
            context (dict): 입력값 맵 {"file_path": "...", ...}
            results (dict): 이전 단계 결과

        Returns:
            치환된 값 또는 원본 template
        """
        if not isinstance(template, str):
            return template

        flat = self.flatten_results(results)
        context = self.flatten_results(context)
        vars_map = {**context, **flat}

        full_match = self.PLACEHOLDER_RE.fullmatch(template)
        if full_match and "|" not in full_match.group(1):
            return self._lookup_value(full_match.group(1), context, results)

        def repl(match: re.Match) -> str:
            expr = match.group(1)
            # 필터 지원: 'key|filter'
            if "|" in expr:
                var, filt = expr.split("|", 1)
                val = vars_map.get(var.strip(), "")
                if filt.strip() == "basename":
                    return os.path.basename(str(val))
                if filt.strip() == "basename_noext":
                    base = os.path.basename(str(val))
                    root, ext = os.path.splitext(base)
                    # 확장자가 실제로 존재하는 경우만 분리
                    if ext and ext.lower() in {
                        ".csv",
                        ".pdf",
                        ".pptx",
                        ".png",
                        ".txt",
                        ".json",
                    }:
                        return root
                    return base
                # TODO 추가 필터는 여기에 구현
                return str(val)
            # 기본 값
            return str(vars_map.get(expr, ""))

        return self.PLACEHOLDER_RE.sub(lambda m: repl(m), template)

    @staticmethod
    def _lookup_value(expr: str, context: Dict[str, Any], results: Dict[str, Any]) -> Any:
        parts = expr.split(".")

        for root in (context, results):
            current: Any = root
            found = True
            for part in parts:
                if isinstance(current, dict) and part in current:
                    current = current[part]
                elif isinstance(current, list) and part.isdigit() and int(part) < len(current):
                    current = current[int(part)]
                else:
                    found = False
                    break
            if found:
                return current

        return ""
