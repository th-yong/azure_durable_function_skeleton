from __future__ import annotations

from typing import Any
import sys
import requests
import json


IndexerProcessError = Exception
IndexerRequestError = requests.RequestException
IndexerJsonDecodeError = json.JSONDecodeError
IndexerTypeValueError = (TypeError, ValueError)
IndexerUnicodeJsonDecodeError = (
    json.JSONDecodeError,
    UnicodeDecodeError
)


def log_exception():
    """
    최근 발생한 예외 메시지를 출력합니다.
    """
    # 현재 처리 중인 예외 정보를 가져옴
    exc_type, exc_value, _ = sys.exc_info()

    # 예외가 없는 경우
    if exc_type is None:
        return "⚠️ 현재 활성 예외가 없습니다."

    # 예외 타입과 메시지만 출력
    return f"[{exc_type.__name__}] {exc_value}"


class PipelineError(Exception):
    """파이프라인 전반(액티비티/오케스트레이터)에서 공통으로 사용하는 표준 예외.

    code와 message를 함께 보관하고, 에러 문자열은 "[CODE] message" 형태로 구성합니다.
    """

    def __init__(self, code: str, message: str, *, cause: Exception | None = None):
        self.code = code
        self.message = message
        super().__init__(f"[{code}] {message}")
        if cause is not None:
            self.__cause__ = cause


class ColumnNotFoundError(PipelineError):
    """Page 컬럼을 찾을 수 없을 때 발생하는 예외"""

    def __init__(self, message: str):
        super().__init__("COLUMN_NOT_FOUND", message)


class InvalidExcelFileError(PipelineError):
    """Excel 파일이 유효하지 않을 때 발생하는 예외"""

    def __init__(self, message: str):
        super().__init__("INVALID_EXCEL_FILE", message)


class MissingPageDataError(PipelineError):
    """STT 데이터에서 일부 페이지 정보가 누락된 경우 발생하는 예외"""

    def __init__(self, message: str):
        super().__init__("MISSING_PAGE_DATA", message)


class ConvertError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("PPTX_TO_PDF_CONVERT_FAILED", message, cause=cause)


class PdfImageExtractionError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("PDF_IMAGE_EXTRACTION_FAILED", message, cause=cause)


class PdfTextExtractionError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("PDF_TEXT_EXTRACTION_FAILED", message, cause=cause)


class PptxMetadataError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("PPTX_METADATA_EXTRACTION_FAILED", message, cause=cause)


class PdfMetadataError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("PDF_METADATA_EXTRACTION_FAILED", message, cause=cause)


class BlobOperationError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("BLOB_OPERATION_FAILED", message, cause=cause)


class AIContentGenerationError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("AI_CONTENT_GENERATION_FAILED", message, cause=cause)


class CsvBuildError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("CSV_BUILD_FAILED", message, cause=cause)


class InvalidInputError(PipelineError):
    def __init__(self, message: str):
        super().__init__("INVALID_INPUT", message)


# Embedding/AI helpers
class EmbeddingGenerationError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("EMBEDDING_GENERATION_FAILED", message, cause=cause)


class IndexInitializationError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("INDEX_INITIALIZATION_FAILED", message, cause=cause)


class ChunkGenerationError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("CHUNK_GENERATION_FAILED", message, cause=cause)


class AggregationError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("AGGREGATION_FAILED", message, cause=cause)


class SearchDeletionError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("SEARCH_DELETION_FAILED", message, cause=cause)


class UploadToSearchError(PipelineError):
    def __init__(self, message: str, *, cause: Exception | None = None):
        super().__init__("UPLOAD_TO_SEARCH_FAILED", message, cause=cause)


class SearchServiceConfigurationError(PipelineError):
    def __init__(self, message: str):
        super().__init__("SEARCH_SERVICE_CONFIGURATION", message)


class SearchInvalidRequestError(PipelineError):
    def __init__(self, message: str):
        super().__init__("SEARCH_INVALID_REQUEST", message)


# 공개 API를 제한할 필요가 없으므로 __all__을 사용하지 않습니다.


# Orchestrator/generic errors
class PlanNotFoundError(PipelineError):
    def __init__(self, message: str):
        super().__init__("PLAN_NOT_FOUND", message)


class DynamicMainRequestError(PipelineError):
    def __init__(self, message: str, *, detail: dict[str, Any], status_code: int = 400):
        super().__init__("DYNAMIC_MAIN_REQUEST_INVALID", message)
        self.user_message = message
        self.detail = detail
        self.status_code = status_code

IndexerInvalidFileError = (
    InvalidExcelFileError,
    ColumnNotFoundError,
    MissingPageDataError,
    InvalidInputError,
)