from typing import Any, Dict

from application.app import app
from utils.log_manager import logger
from utils.sample_search_ingestion import SampleSearchIngestionService


@app.function_name(name="sample_search_uploader_activity")
@app.activity_trigger(input_name="activity_input")
def sample_search_uploader_activity(activity_input: Dict[str, Any]) -> Dict[str, Any]:
    try:
        service = SampleSearchIngestionService()
        result = service.upload_embedded_documents(
            index_name=str(activity_input.get("index_name", "insurance-script-index")),
            documents=activity_input.get("documents", []),
            overwrite_docs=bool(activity_input.get("overwrite_docs", True)),
            create_or_update_index=bool(activity_input.get("create_or_update_index", True)),
            listed_blob_count=int(activity_input.get("listed_blob_count", 0)),
            processed_file_count=int(activity_input.get("processed_file_count", 0)),
            failed_items=activity_input.get("failed_items", []),
        )
        return {"success": True, "result": result}
    except Exception as exc:
        logger.exception("Sample search uploader activity 실패")
        return {"success": False, "error": str(exc), "result": None}
