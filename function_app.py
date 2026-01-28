"""
Sample HTTP Trigger for Durable Functions

이 파일은 sample_orchestrator를 호출하는 HTTP 엔드포인트 예제를 제공합니다.
실제 프로젝트에서는 이 구조를 참고하여 필요한 HTTP 트리거를 구현하세요.
"""

import json
import uuid
from typing import Any, Dict, Mapping, cast

import azure.functions as func
from azure.durable_functions import DurableOrchestrationClient

from application.app import app
from utils.log_manager import logger
from utils.exceptions import log_exception, IndexerProcessError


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
