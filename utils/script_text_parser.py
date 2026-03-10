import re
from hashlib import sha1
from dataclasses import dataclass
from pathlib import PurePosixPath
from typing import Dict, List, Optional


@dataclass
class ScriptDocument:
    chunk_id: str
    blob_name: str
    source_file: str
    folder_name: str
    slide_number: int
    product_category: List[str]
    consultation_stage: Optional[str]
    objection_type: Optional[str]
    tone_style: Optional[str]
    script_text: str
    keywords: List[str]
    compliance_flags: List[str]
    mbti_type: Optional[str]


def extract_stage(text: str) -> Optional[str]:
    stage_patterns = {
        "오프닝/자기소개": [r"본인소개", r"안녕하세요", r"저는.*FP", r"필수화법-2"],
        "니즈환기": [r"니즈환기", r"혹시.*가입", r"걱정", r"필요"],
        "사실전달": [r"사실전달", r"통계", r"조사결과", r"보험개발원"],
        "상품특징": [r"상품특징", r"담보", r"보장", r"특약"],
        "가입제안": [r"가입제안", r"제안", r"가입", r"추천"],
        "정보수집": [r"정보수집", r"이름.*휴대폰", r"본인인증", r"개인정보"],
        "소개요청": [r"소개요청", r"소개", r"추천"],
        "추가연락/팔로업": [r"추가연락", r"팔로업", r"안부", r"터치"],
    }
    for stage, patterns in stage_patterns.items():
        if any(re.search(pattern, text, re.IGNORECASE) for pattern in patterns):
            return stage
    return None


def extract_product_category(text: str) -> List[str]:
    category_keywords = {
        "자동차/운전자": [r"운전자", r"자동차", r"교통사고", r"형사합의금"],
        "실손의료": [r"실손", r"의료비", r"입원.*통원", r"비급여"],
        "암": [r"암보험", r"암.*진단", r"항암", r"암.*치료"],
        "치매/간병": [r"치매", r"간병", r"요양", r"리치간병"],
        "화재/가정": [r"화재", r"주택", r"아파트", r"가정생활"],
        "자녀": [r"자녀", r"아이", r"출산율", r"자녀보험"],
        "여성건강": [r"여성", r"시그니처", r"유방암", r"여성건강"],
        "유병자": [r"유병자", r"당뇨", r"고혈압", r"고지혈증"],
        "연금/저축": [r"연금", r"저축", r"시드머니", r"목돈"],
        "건강/종합": [r"건강보험", r"종합", r"보장분석"],
    }
    categories = []
    for category, keywords in category_keywords.items():
        if any(re.search(keyword, text, re.IGNORECASE) for keyword in keywords):
            categories.append(category)
    return categories or ["건강/종합"]


def extract_objection_type(text: str) -> Optional[str]:
    objection_patterns = {
        "가격부담": [r"비싸", r"부담", r"돈.*없", r"보험료.*많"],
        "필요없음": [r"필요.*없", r"안.*필요", r"가입.*안"],
        "나중에/생각중": [r"나중", r"생각.*해", r"고민", r"망설"],
        "기존보험있음": [r"이미.*가입", r"보험.*많", r"기존"],
        "해약우려": [r"해약", r"손해", r"중간.*그만"],
        "신뢰부족": [r"믿.*안", r"의심", r"불신"],
        "보험료과다": [r"보험료.*많", r"과다", r"너무.*많"],
    }
    for objection_type, patterns in objection_patterns.items():
        if any(re.search(pattern, text, re.IGNORECASE) for pattern in patterns):
            return objection_type
    return None


def extract_tone_style(text: str) -> Optional[str]:
    if re.search(r"고객님.*감사|공감|이해", text, re.IGNORECASE):
        return "공감형"
    if re.search(r"통계|데이터|조사결과|보험개발원", text, re.IGNORECASE):
        return "팩트형"
    if re.search(r"안심|걱정.*마|괜찮", text, re.IGNORECASE):
        return "안심형"
    if len(text.split()) < 50:
        return "간결형"
    if re.search(r"준비|시작|지금|바로", text, re.IGNORECASE):
        return "동기부여형"
    return None


def extract_keywords(text: str, max_keywords: int = 10) -> List[str]:
    stopwords = {"고객님", "보험", "가입", "상품", "보장", "담보", "이", "가", "을", "를", "에", "의"}
    words = [word for word in re.findall(r"[가-힣]{2,}", text) if word not in stopwords]
    frequencies: Dict[str, int] = {}
    for word in words:
        frequencies[word] = frequencies.get(word, 0) + 1
    return [word for word, _count in sorted(frequencies.items(), key=lambda item: (-item[1], item[0]))[:max_keywords]]


def extract_compliance_flags(text: str) -> List[str]:
    flags = []
    if re.search(r"무조건|반드시.*보장|100%.*확실", text, re.IGNORECASE):
        flags.append("확약금지")
    if re.search(r"최고|최대|절대|완벽", text, re.IGNORECASE):
        flags.append("과장금지")
    if re.search(r"다른.*보험.*비교|경쟁사|타사", text, re.IGNORECASE):
        flags.append("비교금지")
    if re.search(r"수익.*보장|이자.*보장|확정.*수익", text, re.IGNORECASE):
        flags.append("수익보장금지")
    return flags


def extract_mbti_type(text: str) -> Optional[str]:
    match = re.search(
        r"(ISTJ|ISFJ|INFJ|INTJ|ISTP|ISFP|INFP|INTP|ESTP|ESFP|ENFP|ENTP|ESTJ|ESFJ|ENFJ|ENTJ)",
        text,
        re.IGNORECASE,
    )
    return match.group(1).upper() if match else None


def parse_slide_documents(blob_name: str, raw_text: str) -> List[ScriptDocument]:
    folder_name = PurePosixPath(blob_name).stem
    parts = re.split(r"=== (.+?) ===", raw_text)
    documents: List[ScriptDocument] = []

    for index in range(1, len(parts), 2):
        if index + 1 >= len(parts):
            break

        slide_filename = parts[index].strip()
        slide_text = parts[index + 1].strip()
        if len(slide_text) < 10:
            continue

        slide_number = _extract_slide_number(slide_filename, fallback=(index // 2) + 1)
        chunk_id = _build_chunk_id(blob_name, slide_filename, slide_number)
        documents.append(
            ScriptDocument(
                chunk_id=chunk_id,
                blob_name=blob_name,
                source_file=f"{folder_name}/{slide_filename}",
                folder_name=folder_name,
                slide_number=slide_number,
                product_category=extract_product_category(slide_text),
                consultation_stage=extract_stage(slide_text),
                objection_type=extract_objection_type(slide_text),
                tone_style=extract_tone_style(slide_text),
                script_text=slide_text,
                keywords=extract_keywords(slide_text),
                compliance_flags=extract_compliance_flags(slide_text),
                mbti_type=extract_mbti_type(slide_text),
            )
        )

    return documents


def _extract_slide_number(slide_filename: str, fallback: int) -> int:
    number_matches = re.findall(r"(\d+)", slide_filename)
    if len(number_matches) == 1 and int(number_matches[0]) <= 999:
        return int(number_matches[0])
    return fallback


def _build_chunk_id(blob_name: str, slide_filename: str, slide_number: int) -> str:
    digest = sha1(f"{blob_name}:{slide_filename}".encode("utf-8")).hexdigest()[:12]
    return f"doc_{digest}_slide_{slide_number:02d}"
