"""
Sample Activity 예제

이 파일은 Azure Durable Functions의 Activity 함수 구조를 참고할 수 있도록 제공됩니다.
실제 프로젝트에서는 이 구조를 참고하여 필요한 Activity 함수를 구현하세요.
"""

from typing import Dict, Any
from application.app import app
from utils.log_manager import logger, log_orch_event
from utils.exceptions import PipelineError


@app.function_name(name="sample_activity")
@app.activity_trigger(input_name="activity_input")
def sample_activity(activity_input: Dict[str, Any]) -> Dict[str, Any]:
    """
    샘플 Activity 함수입니다.
    
    Args:
        activity_input: Activity 입력 데이터
            예: {
                "file_path": "documents/sample.pdf",
                "document_id": "doc-123",
                ... 기타 필드들
            }
    
    Returns:
        Dict[str, Any]: Activity 실행 결과
            예: {
                "success": True,
                "result": {
                    "processed_file": "documents/sample.pdf",
                    "status": "completed"
                }
            }
    """
    try:
        # 입력 검증
        file_path = activity_input.get("file_path", "")
        document_id = activity_input.get("document_id", "")
        
        if not file_path:
            raise PipelineError("INVALID_INPUT", "file_path가 필요합니다.")
        
        logger.info(f"Sample activity 시작: file_path={file_path}, document_id={document_id}")
        
        # 여기에 실제 작업 로직을 구현합니다
        # 예: 파일 처리, 데이터 변환, 외부 API 호출 등
        
        # 샘플 처리 (실제로는 여기에 비즈니스 로직이 들어갑니다)
        result = {
            "processed_file": file_path,
            "status": "completed",
            "message": "Sample activity completed successfully"
        }
        
        logger.info(f"Sample activity 완료: {result}")
        
        return {
            "success": True,
            "result": result
        }
        
    except Exception as e:
        error_msg = str(e)
        logger.error(f"Sample activity 실패: {error_msg}")
        
        return {
            "success": False,
            "error": error_msg,
            "result": None
        }

