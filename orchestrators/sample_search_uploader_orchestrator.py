from azure.durable_functions import DurableOrchestrationContext

from application.app import app, retry_opts
from utils.log_manager import log_orch_event


@app.function_name(name="sample_search_uploader_orchestrator")
@app.orchestration_trigger(context_name="context")
def sample_search_uploader_orchestrator(context: DurableOrchestrationContext):
    payload = context.get_input() or {}
    instance_id = context.instance_id
    document_id = str(payload.get("document_id", ""))
    result = yield context.call_activity_with_retry(
        "sample_search_uploader_activity",
        retry_opts,
        payload,
    )
    if not isinstance(result, dict) or result.get("success") is False:
        error_message = result.get("error") if isinstance(result, dict) else "Activity 실행에 실패했습니다."
        log_orch_event(
            message="Sample search uploader orchestrator failed",
            instance_id=instance_id,
            status="Failed",
            orchestrator="sample_search_uploader_orchestrator",
            activity="sample_search_uploader_activity",
            error=error_message or "",
            document_id=document_id,
        )
        return {"success": False, "status": "failed", "error": error_message}
    return {"success": True, "status": "succeeded", "result": result.get("result", {})}
