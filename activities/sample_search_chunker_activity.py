from typing import Any, Dict

from application.app import app
from utils.log_manager import logger
from utils.sample_search_ingestion import SampleSearchIngestionService


@app.function_name(name="sample_search_chunker_activity")
@app.activity_trigger(input_name="activity_input")
def sample_search_chunker_activity(activity_input: Dict[str, Any]) -> Dict[str, Any]:
    try:
        service = SampleSearchIngestionService()
        result = service.chunk_blob_documents(activity_input.get("blob_names", []))
        return {"success": True, "result": result}
    except Exception as exc:
        logger.exception("Sample search chunker activity 실패")
        return {"success": False, "error": str(exc), "result": None}
