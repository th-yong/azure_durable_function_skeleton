"""
Sample HTTP Trigger for Durable Functions

이 파일은 sample_orchestrator를 호출하는 HTTP 엔드포인트 예제를 제공합니다.
실제 프로젝트에서는 이 구조를 참고하여 필요한 HTTP 트리거를 구현하세요.
"""

import json
import os
import uuid
from typing import Any, Dict, Mapping, cast

import azure.functions as func
from azure.durable_functions import DurableOrchestrationClient

from application.app import app
from utils.log_manager import logger
from utils.exceptions import log_exception, IndexerProcessError

# 오케스트레이터·액티비티 등록 (import 시 @app 데코레이터가 실행됨)
import orchestrators.sample_orchestrator  # noqa: F401
import orchestrators.sample_loader_orchestrator  # noqa: F401
import orchestrators.sample_search_loader_orchestrator  # noqa: F401
import orchestrators.sample_search_chunker_orchestrator  # noqa: F401
import orchestrators.sample_search_embedder_orchestrator  # noqa: F401
import orchestrators.sample_search_uploader_orchestrator  # noqa: F401
import activities.sample_activity  # noqa: F401
import activities.sample_search_loader_activity  # noqa: F401
import activities.sample_search_chunker_activity  # noqa: F401
import activities.sample_search_embedder_activity  # noqa: F401
import activities.sample_search_uploader_activity  # noqa: F401


@app.function_name(name="http_health")
@app.route(
    route="health",
    methods=["GET"],
    auth_level=func.AuthLevel.ANONYMOUS,
)
def http_health(req: func.HttpRequest) -> func.HttpResponse:
    """
    헬스체크 엔드포인트. GET /api/health
    - 200: 서비스 정상
    - 503: 필수 의존성 없음(환경변수/스토리지 등)
    """
    checks: Dict[str, str] = {}
    status = "healthy"
    status_code = 200

    def _mark_degraded():
        nonlocal status
        status = "degraded"

    # --- AzureWebJobsStorage ---
    storage = os.getenv("AzureWebJobsStorage")
    if not storage:
        checks["AzureWebJobsStorage"] = "missing"
        _mark_degraded()
    else:
        checks["AzureWebJobsStorage"] = "ok"

    # --- Blob Storage ---
    blob_conn = os.getenv("DURABLE_AZURE_BLOB_CONN_STR") or os.getenv("durable-azure-blob-conn-str")
    blob_cont = os.getenv("DURABLE_AZURE_BLOB_CONT_NAME") or os.getenv("durable-azure-blob-cont-name")

    checks["blob_connection"] = "ok" if blob_conn else "missing"
    checks["blob_container"] = blob_cont if blob_cont else "missing"
    if not blob_conn:
        _mark_degraded()

    if blob_conn and blob_cont:
        try:
            from utils.blob_manager import BlobStorageManager
            mgr = BlobStorageManager(conn_str=blob_conn, container_name=blob_cont)
            mgr.container_client.get_container_properties()
            checks["blob_reachability"] = "ok"
        except Exception as e:
            checks["blob_reachability"] = f"error: {str(e)[:80]}"
            _mark_degraded()

    # --- Azure AI Search ---
    search_endpoint = os.getenv("DURABLE_AZURE_SEARCH_ENDPOINT")
    search_credential = os.getenv("DURABLE_AZURE_SEARCH_CREDENTIAL")

    if not search_endpoint or not search_credential:
        checks["ai_search"] = "missing"
        _mark_degraded()
    else:
        try:
            import urllib.request
            req_search = urllib.request.Request(
                f"{search_endpoint.rstrip('/')}/servicestats?api-version=2024-07-01",
                headers={"api-key": search_credential},
            )
            with urllib.request.urlopen(req_search, timeout=5) as resp:
                checks["ai_search"] = "ok" if resp.status == 200 else f"status:{resp.status}"
        except Exception as e:
            checks["ai_search"] = f"error: {str(e)[:80]}"
            _mark_degraded()

    # --- Azure OpenAI ---
    openai_endpoint = os.getenv("DURABLE_AZURE_OPENAI_ENDPOINT")
    openai_key = os.getenv("DURABLE_AZURE_OPENAI_CREDENTIAL")
    openai_version = os.getenv("DURABLE_AZURE_OPENAI_API_VERSION", "")

    if not openai_endpoint or not openai_key:
        checks["openai"] = "missing"
        _mark_degraded()
    else:
        try:
            import urllib.request
            req_oai = urllib.request.Request(
                f"{openai_endpoint.rstrip('/')}/openai/models?api-version={openai_version}",
                headers={"api-key": openai_key},
            )
            with urllib.request.urlopen(req_oai, timeout=5) as resp:
                checks["openai"] = "ok" if resp.status == 200 else f"status:{resp.status}"
        except Exception as e:
            checks["openai"] = f"error: {str(e)[:80]}"
            _mark_degraded()

    # --- Application Insights ---
    appinsights = os.getenv("APPLICATIONINSIGHTS_CONNECTION_STRING")
    checks["application_insights"] = "ok" if appinsights else "missing"

    if status == "degraded":
        status_code = 503

    body = {
        "status": status,
        "checks": checks,
    }
    return func.HttpResponse(
        json.dumps(body, ensure_ascii=False),
        status_code=status_code,
        mimetype="application/json",
    )


@app.function_name(name="http_start_sample_orchestrator")
@app.durable_client_input(client_name="client")
@app.route(
    route="start-sample-orchestrator",
    methods=["POST"],
    auth_level=func.AuthLevel.ANONYMOUS
)
async def http_start_sample_orchestrator(
    req: func.HttpRequest,
    client: DurableOrchestrationClient
) -> func.HttpResponse:
    """
    sample_orchestrator를 시작하는 HTTP 트리거 샘플입니다.
    
    요청 본문 예시:
    {
        "category_code": "sample",
        "file_extension": "pdf",
        "file_path": {
            "pdf": "documents/sample.pdf"
        },
        "document_id": "doc-123"
    }
    """
    try:
        # 요청 본문 파싱
        try:
            body = req.get_json() if req.get_body() else {}
        except ValueError:
            logger.warning("HTTP 요청 본문 JSON 파싱 실패")
            body = {}
        
        if isinstance(body, str):
            try:
                body = json.loads(body)
            except (json.JSONDecodeError, IndexerProcessError):
                body = {}
        
        if not isinstance(body, Mapping):
            return func.HttpResponse(
                json.dumps(
                    {"detail": "Request body must be a JSON object."},
                    ensure_ascii=False
                ),
                status_code=400,
                mimetype="application/json",
            )
        
        raw_body = cast(Dict[str, Any], body)
        
        # 필수 필드 검증
        category_code = raw_body.get("category_code", "sample")
        file_extension = raw_body.get("file_extension", "pdf")
        file_path = raw_body.get("file_path", {})
        document_id = raw_body.get("document_id", str(uuid.uuid4()))
        
        # file_path 정규화 (documents/ 접두사 추가)
        if isinstance(file_path, dict):
            for key in ["pdf", "pptx", "json", "xls", "csv"]:
                if key in file_path and file_path[key]:
                    path = str(file_path[key])
                    if not path.startswith("documents/"):
                        file_path[key] = f"documents/{path.lstrip('/')}"
        
        # 오케스트레이터 입력 준비
        orchestrator_input = {
            "category_code": category_code,
            "file_extension": file_extension,
            "file_path": file_path,
            "document_id": document_id,
            **{k: v for k, v in raw_body.items() 
               if k not in ["category_code", "file_extension", "file_path", "document_id"]}
        }
        
        # 오케스트레이터 시작
        instance_id = await client.start_new(
            orchestration_function_name="sample_orchestrator",
            client_input=orchestrator_input,
        )
        
        logger.info(
            f"Sample orchestrator 시작됨: instance_id={instance_id}, "
            f"category_code={category_code}, file_extension={file_extension}"
        )
        
        # 상태 확인 응답 반환
        return client.create_check_status_response(req, instance_id)
        
    except Exception as e:
        error_msg = f"서버 오류: {log_exception()}"
        logger.error(f"HTTP 트리거 실행 중 오류 발생: {error_msg}")
        
        return func.HttpResponse(
            json.dumps({"detail": error_msg}, ensure_ascii=False),
            status_code=500,
            mimetype="application/json",
        )


@app.function_name(name="http_start_sample_search_index_ingest")
@app.durable_client_input(client_name="client")
@app.route(
    route="sample-search-index-ingest",
    methods=["POST"],
    auth_level=func.AuthLevel.ANONYMOUS,
)
async def http_start_sample_search_index_ingest(
    req: func.HttpRequest,
    client: DurableOrchestrationClient,
) -> func.HttpResponse:
    """
    Blob text -> embedding -> Azure AI Search 업로드 Durable 샘플 시작 엔드포인트.
    """
    try:
        try:
            body = req.get_json() if req.get_body() else {}
        except ValueError:
            body = {}

        if isinstance(body, str):
            try:
                body = json.loads(body)
            except json.JSONDecodeError:
                body = {}

        if not isinstance(body, Mapping):
            return func.HttpResponse(
                json.dumps({"detail": "Request body must be a JSON object."}, ensure_ascii=False),
                status_code=400,
                mimetype="application/json",
            )

        raw_body = cast(Dict[str, Any], body)
        orchestrator_input = {
            "category_code": "search_ingestion",
            "file_extension": "ingest",
            "blob_prefix": str(raw_body.get("blob_prefix", "processing/speech/text/")),
            "index_name": str(raw_body.get("index_name", "insurance-script-index")),
            "create_or_update_index": bool(raw_body.get("create_or_update_index", True)),
            "overwrite_docs": bool(raw_body.get("overwrite_docs", True)),
            "max_files": int(raw_body["max_files"]) if raw_body.get("max_files") is not None else None,
            "document_id": str(raw_body.get("document_id", str(uuid.uuid4()))),
        }

        instance_id = await client.start_new(
            orchestration_function_name="sample_orchestrator",
            client_input=orchestrator_input,
        )
        logger.info(
            "Sample search ingestion plan 시작됨: instance_id=%s, blob_prefix=%s",
            instance_id,
            orchestrator_input["blob_prefix"],
        )
        return client.create_check_status_response(req, instance_id)
    except Exception as e:
        logger.exception("Sample search ingestion 실패")
        return func.HttpResponse(
            json.dumps({"success": False, "detail": str(e)}, ensure_ascii=False),
            status_code=500,
            mimetype="application/json",
        )
