import logging
import os
import json
from datetime import datetime
from opencensus.ext.azure.log_exporter import AzureLogHandler
from utils.blob_manager import BlobStorageManager
from dotenv import load_dotenv
load_dotenv() 

class CustomDimensionsFilter(logging.Filter):
    """Record에 필요한 속성이 모두 있을 때 custom_dimensions를 자동 추가"""

    _FIELDS = [
        "instance_id",
        "orchestrator",
        "sub_orchestrator",
        "activity",
        "status",
        "error",
        "detail",
        "filename",
        "document_id",
    ]

    def filter(self, record):
        # 모든 필드가 record에 존재하는지 한 번에 검사
        if all(hasattr(record, field) for field in self._FIELDS):
            record.custom_dimensions = {
                field: getattr(record, field) for field in self._FIELDS
            }
        return True

def get_logger(name: str = "durable-logger") -> logging.Logger:
    """
    Azure Functions 환경에 최적화된 로거를 반환합니다.
    로컬 개발 환경에서는 중복 로그를 방지합니다.
    """
    
    logger = logging.getLogger(name)

    # 이미 설정된 로거는 재설정하지 않음
    if logger.handlers:
        return logger

    # 프로덕션 환경: Application Insights 핸들러 추가
    conn_str = os.getenv("APPLICATIONINSIGHTS_CONNECTION_STRING")

    if conn_str:
        azure_handler = AzureLogHandler(connection_string=conn_str)
        logger.addHandler(azure_handler)

    # 콘솔 출력도 추가 (프로덕션에서 디버깅용)
    console_handler = logging.StreamHandler()
    console_handler.setFormatter(
        logging.Formatter("%(asctime)s - %(name)s - %(levelname)s - %(message)s")
    )
    logger.addHandler(console_handler)
    logger.setLevel(logging.INFO)
    logger.addFilter(CustomDimensionsFilter())
    return logger


# 기본 로거 인스턴스
logger = get_logger()


def _save_log_to_blob(log_data: dict):
    """
    폐쇄망 환경에서 Blob Storage에 로그를 저장합니다.
    log_info/{date}/{instance_id 또는 document_id}.log 형태로 저장됩니다.
    """
    try:
        
        blob_mgr = BlobStorageManager(
            conn_str=os.getenv("DURABLE_AZURE_BLOB_CONN_STR") or os.getenv("durable-azure-blob-conn-str"),
            container_name=os.getenv("DURABLE_AZURE_BLOB_CONT_NAME") or os.getenv("durable-azure-blob-cont-name") or "documents",
        )
        
        # 파일명 결정: instance_id > document_id > general
        file_id = log_data.get("instance_id") or log_data.get("document_id") or "general"
        
        # 날짜별 폴더 구조
        today = datetime.now().strftime("%Y-%m-%d")
        blob_name = f"log_info/{today}/{file_id}.log"
        
        # JSON 형태로 로그 엔트리 생성
        log_entry = json.dumps(log_data, ensure_ascii=False)
        
        
        # 기존 로그 읽고 추가 (append 방식)
        existing_content = ""
        try:
            existing_content = blob_mgr.download_blob(blob_name).decode('utf-8')
        except Exception:
            pass
        
        new_content = existing_content + log_entry + "\n"
        blob_mgr.upload_blob(blob_name, new_content.encode('utf-8'), overwrite=True)
        
    except Exception:
        # 로그 저장 실패해도 메인 로직에 영향 주지 않음
        pass



def log_orch_event(
    message: str,
    instance_id: str,
    status: str,
    orchestrator: str = "",
    sub_orchestrator: str = "",
    activity: str = "",
    error: str = "",
    detail: str = "",
    filename: str = "",
    logger=logger,
    document_id: str = "",
    warning: bool = False
):
    
    if warning:
        logger.warning(
            message,
            extra={
                "custom_dimensions": {
                    "instance_id": instance_id,
                    "orchestrator": orchestrator,
                    "sub_orchestrator": sub_orchestrator,
                    "activity": activity,
                    "status": status,
                    "error": error,
                    "detail": detail,
                    "filename": filename,
                    "document_id" : document_id
                }
            },
        )
    else:
        if error:
                # Blob Storage에 로그 저장 (폐쇄망 환경용)
            log_data = {
                "timestamp": datetime.now().isoformat(),
                "level": "WARNING" if warning else ("ERROR" if error else "INFO"),
                "message": message,
                "instance_id": instance_id,
                "orchestrator": orchestrator,
                "sub_orchestrator": sub_orchestrator,
                "activity": activity,
                "status": status,
                "error": error,
                "detail": detail,
                "filename": filename,
                "document_id": document_id
            }
            _save_log_to_blob(log_data)
            
            
            logger.error(
                message,
                extra={
                    "custom_dimensions": {
                        "instance_id": instance_id,
                        "orchestrator": orchestrator,
                        "sub_orchestrator": sub_orchestrator,
                        "activity": activity,
                        "status": status,
                        "error": error,
                        "detail": detail,
                        "filename": filename,
                        "document_id" : document_id
                    }
                },
            )
        else:
            logger.info(
                message,
                extra={
                    "custom_dimensions": {
                        "instance_id": instance_id,
                        "orchestrator": orchestrator,
                        "sub_orchestrator": sub_orchestrator,
                        "activity": activity,
                        "status": status,
                        "error": error,
                        "detail": detail,
                        "filename": filename,
                        "document_id" : document_id
                    }
                },
            )

