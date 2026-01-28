import azure.durable_functions as df
from azure.durable_functions import RetryOptions
from datetime import timedelta

import os
import azure.functions as func

from application.env_loader import load_env_with_keyvault
from utils.log_manager import logger


### retry 옵션 설정
retry_opts = RetryOptions(
    first_retry_interval_in_milliseconds=5000,  # 최초 재시도까지 대기
    max_number_of_attempts=3,  # 총 시도 횟수 (초기 1 + 재시도 2)
)
retry_opts.backoff_coefficient = 2.0  # 지수 백오프(5s, 10s, 20s, …)
retry_opts.max_retry_interval = timedelta(minutes=1)  # 각 시도 간 최대 대기 시간

# 필수 환경 변수 목록 (프로젝트별로 필요에 따라 수정)
REQUIRED_ENV_KEYS = [
    # Azure Blob Storage
    "durable-azure-blob-conn-str",
    "durable-azure-blob-cont-name",
    # 기타 필요시 추가
]

# 환경 변수 로드 (Key Vault 지원)
load_env_with_keyvault(REQUIRED_ENV_KEYS)

# Durable Functions 앱 인스턴스 생성
app = df.DFApp(http_auth_level=func.AuthLevel.ANONYMOUS)
