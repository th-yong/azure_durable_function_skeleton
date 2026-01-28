"""
Sample Loader Orchestrator (Sub Orchestrator)

이 sub orchestrator는 main orchestrator에서 호출되며,
activity 함수를 호출하여 실제 작업을 수행합니다.
"""

from typing import Dict, Any
from azure.durable_functions import DurableOrchestrationContext

from application.app import app, retry_opts
from utils.log_manager import log_orch_event
from utils.exceptions import IndexerProcessError, log_exception


@app.function_name(name="sample_loader_orchestrator")
@app.orchestration_trigger(context_name="context")
def sample_loader_orchestrator(context: DurableOrchestrationContext):
    """
    Sample Loader Sub Orchestrator
    
    Main orchestrator에서 호출되는 sub orchestrator로,
    sample_activity를 호출하여 파일 로딩 작업을 수행합니다.
    
    입력 예시:
    {
        "file_path": "documents/sample.pdf",
        "document_id": "doc-123",
        ... 기타 필드들
    }
    """
    payload = context.get_input() or {}
    instance_id = context.instance_id
    file_path = payload.get("file_path", "")
    document_id = payload.get("document_id", "")
    
    try:
        log_orch_event(
            message="Sample loader orchestrator started",
            instance_id=instance_id,
            status="Started",
            orchestrator="sample_loader_orchestrator",
            filename=file_path,
            document_id=document_id
        )
        
        # Activity 호출
        activity_result = yield context.call_activity_with_retry(
            "sample_activity",
            retry_opts,
            {
                "file_path": file_path,
                "document_id": document_id,
                **{k: v for k, v in payload.items() 
                   if k not in ["file_path", "document_id"]}
            },
        )
        
        # 결과 확인
        if not isinstance(activity_result, dict) or activity_result.get("success") is False:
            error_message = (
                activity_result.get("error")
                if isinstance(activity_result, dict) and activity_result.get("error")
                else "Activity 실행에 실패했습니다."
            )
            
            log_orch_event(
                message="Activity 실행 실패",
                instance_id=instance_id,
                status="Failed",
                orchestrator="sample_loader_orchestrator",
                activity="sample_activity",
                filename=file_path,
                error=error_message,
                document_id=document_id
            )
            
            return {
                "success": False,
                "status": "failed",
                "error": error_message
            }
        
        log_orch_event(
            message="Sample loader orchestrator completed",
            instance_id=instance_id,
            status="Completed",
            orchestrator="sample_loader_orchestrator",
            activity="sample_activity",
            filename=file_path,
            document_id=document_id
        )
        
        return {
            "success": True,
            "status": "succeeded",
            "result": activity_result.get("result", {}),
        }
        
    except IndexerProcessError:
        log_orch_event(
            message="Sample loader orchestrator failed",
            instance_id=instance_id,
            status="Failed",
            orchestrator="sample_loader_orchestrator",
            error=f"Orchestrator 실행 중 에러 발생: {log_exception()}",
            filename=file_path,
            document_id=document_id
        )
        raise

