from typing import Any, Dict

from application.app import app
from utils.log_manager import logger
from utils.sample_search_ingestion import SampleSearchIngestionService


@app.function_name(name="sample_search_loader_activity")
@app.activity_trigger(input_name="activity_input")
def sample_search_loader_activity(activity_input: Dict[str, Any]) -> Dict[str, Any]:
    try:
        service = SampleSearchIngestionService()
        result = service.load_blob_documents(
            blob_prefix=str(activity_input.get("blob_prefix", "processing/speech/text/")),
            max_files=int(activity_input["max_files"]) if activity_input.get("max_files") is not None else None,
        )
        return {"success": True, "result": result}
    except Exception as exc:
        logger.exception("Sample search loader activity 실패")
        return {"success": False, "error": str(exc), "result": None}
