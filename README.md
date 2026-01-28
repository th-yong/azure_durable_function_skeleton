# Azure Durable Functions Skeleton

Azure Durable Functions를 사용한 범용 워크플로우 오케스트레이션 스켈레톤 프로젝트입니다.

## 개요

이 프로젝트는 Azure Durable Functions를 활용하여 복잡한 워크플로우를 오케스트레이션하기 위한 범용 skeleton 구조를 제공합니다. YAML 플랜 기반의 동적 실행 구조를 통해 다양한 비즈니스 로직을 쉽게 구현할 수 있습니다.

## 주요 특징

- **YAML 플랜 기반 동적 실행**: YAML 파일로 워크플로우 단계를 정의하고 순차 실행
- **3-Tier 아키텍처**: Main Orchestrator → Sub Orchestrator → Activity 구조
- **템플릿 시스템**: 이전 단계 결과를 다음 단계에 전달하는 템플릿 플레이스홀더 지원
- **에러 처리**: 표준화된 예외 처리 및 로깅 시스템
- **범용 구조**: 특정 프로젝트에 종속되지 않는 범용 skeleton 제공

## 프로젝트 구조

```
azure_durable_function_skeleton/
├── activities/              # Activity 함수들 (실제 작업 수행)
│   └── sample_activity.py
├── application/            # 애플리케이션 설정
│   ├── app.py             # Durable Functions 앱 설정
│   └── env_loader.py      # 환경 변수 로더 (Key Vault 지원)
├── orchestrators/          # Orchestrator 함수들
│   ├── sample_orchestrator.py        # Main Orchestrator
│   └── sample_loader_orchestrator.py # Sub Orchestrator
├── plans/                  # YAML 플랜 파일들
│   └── sample_plan.yml
├── utils/                  # 유틸리티 모듈
│   ├── blob_manager.py     # Azure Blob Storage 관리
│   ├── exceptions.py       # 예외 처리 클래스
│   ├── log_manager.py      # 로깅 관리
│   └── template_manager.py # 템플릿 해석 및 플랜 로딩
├── function_app.py         # HTTP 트리거 엔드포인트
├── host.json               # Azure Functions 호스트 설정
├── local.settings.json     # 로컬 개발 환경 설정
└── pyproject.toml          # 프로젝트 의존성
```

## 아키텍처

### 실행 흐름

```
HTTP Trigger (function_app.py)
    ↓
Main Orchestrator (sample_orchestrator)
    ↓ (YAML plan 읽기)
Sub Orchestrator (sample_loader_orchestrator)
    ↓
Activity (sample_activity)
    ↓
결과 반환
```

### 컴포넌트 설명

1. **Main Orchestrator** (`sample_orchestrator.py`)
   - YAML 플랜을 읽어 단계별로 sub orchestrator를 호출
   - 템플릿 해석을 통한 동적 입력 생성
   - 전체 파이프라인 상태 관리

2. **Sub Orchestrator** (`sample_loader_orchestrator.py`)
   - Main orchestrator에서 호출되는 단계별 orchestrator
   - Activity 함수를 호출하여 실제 작업 수행
   - 단계별 결과 반환

3. **Activity** (`sample_activity.py`)
   - 실제 비즈니스 로직을 수행하는 함수
   - 재시도 및 에러 처리 포함

4. **TemplateManager** (`utils/template_manager.py`)
   - YAML 플랜 로딩 및 캐싱
   - 템플릿 플레이스홀더 해석 (`{key}`, `{key|basename}` 등)
   - 이전 단계 결과 평탄화

## 설치 및 설정

### 필수 요구사항

- Python >= 3.12
- Azure Functions Core Tools
- Azure 구독 (선택사항, 로컬 개발 시 Azurite 사용 가능)

### 의존성 설치

```bash
uv sync
```

### 환경 변수 설정

`.env.sample` 파일을 참고하여 환경 변수를 설정합니다. 로컬 개발 시에는 `.env` 파일을 생성하고, Azure Functions 배포 시에는 `local.settings.json`의 `Values` 섹션에 설정합니다.

`.env.sample` 파일 내용:

```bash
# 자동으로 Azure에서 정의되는 설정 (App Service/Azure Functions 플랫폼)
WEBSITE_HOSTNAME=localhost:7071
AzureWebJobsStorage="UseDevelopmentStorage=true;DevelopmentStorageProxyUri=http://host.docker.internal:10000"
APPLICATIONINSIGHTS_CONNECTION_STRING=""

# Azure Key Vault 설정
# Key Vault URL (선택사항: 설정하지 않으면 Key Vault에서 환경변수를 가져오지 않습니다)
KEYVAULT_URL=""

# Azure Blob Storage 설정
durable-azure-blob-conn-str=""
durable-azure-blob-cont-name=""
durable-azure-blob-api-key=""

# Azure Search 설정
durable-azure-search-endpoint=""
durable-azure-search-api-key=""

# Azure OpenAI 설정
durable-azure-openai-endpoint=""
durable-azure-openai-key=""
durable-azure-openai-api-version=""
durable-azure-openai-embedding-deployment=""
durable-azure-openai-document-search-deployment=""
durable-azure-openai-deployment=""
```

`local.settings.json` 형식:

```json
{
  "Values": {
    "WEBSITE_HOSTNAME": "localhost:7071",
    "AzureWebJobsStorage": "UseDevelopmentStorage=true;DevelopmentStorageProxyUri=http://host.docker.internal:10000",
    "APPLICATIONINSIGHTS_CONNECTION_STRING": "",
    "KEYVAULT_URL": "",
    "durable-azure-blob-conn-str": "",
    "durable-azure-blob-cont-name": "",
    "durable-azure-blob-api-key": "",
    "durable-azure-search-endpoint": "",
    "durable-azure-search-api-key": "",
    "durable-azure-openai-endpoint": "",
    "durable-azure-openai-key": "",
    "durable-azure-openai-api-version": "",
    "durable-azure-openai-embedding-deployment": "",
    "durable-azure-openai-document-search-deployment": "",
    "durable-azure-openai-deployment": ""
  }
}
```

## 사용 방법

### 1. YAML 플랜 작성

`plans/sample_plan.yml` 파일에 워크플로우 단계를 정의합니다:

```yaml
pdf:
  loader:
    orchestrator_name: sample_loader_orchestrator
    orchestrator_input:
      file_path: "{file_path.pdf}"
  
  chunker:
    orchestrator_name: sample_chunker_orchestrator
    orchestrator_input:
      src_blob_path: "{loader.result.result.processed_file}"
```

### 2. HTTP 요청으로 오케스트레이터 시작

```bash
curl -X POST http://localhost:7071/api/start-sample-orchestrator \
  -H "Content-Type: application/json" \
  -d '{
    "category_code": "sample",
    "file_extension": "pdf",
    "file_path": {
      "pdf": "documents/sample.pdf"
    },
    "document_id": "doc-123"
  }'
```

### 3. 오케스트레이터 상태 확인

응답으로 받은 `statusQueryGetUri`를 사용하여 실행 상태를 확인할 수 있습니다.

## 템플릿 플레이스홀더

YAML 플랜에서 이전 단계의 결과를 참조하기 위해 템플릿 플레이스홀더를 사용할 수 있습니다:

- `{key}`: 컨텍스트 또는 이전 단계 결과에서 값 가져오기
- `{key|basename}`: 파일 경로에서 파일명만 추출
- `{key|basename_noext}`: 파일 경로에서 확장자 제외한 파일명 추출

예시:
```yaml
orchestrator_input:
  src_path: "{loader.result.result.processed_file}"
  output_name: "{loader.result.result.processed_file|basename_noext}_processed"
```

## 로컬 개발

### Azure Functions Core Tools 실행

```bash
func start
```

### 로컬 스토리지 (Azurite)

로컬 개발 시 Azurite를 사용하여 Azure Storage를 에뮬레이션할 수 있습니다:

```bash
azurite --silent --location ./__azurite_db --debug ./__azurite_db/debug.log
```

## 주요 유틸리티

### BlobStorageManager

Azure Blob Storage 작업을 위한 유틸리티 클래스:

```python
from utils.blob_manager import BlobStorageManager

blob_mgr = BlobStorageManager(
    conn_str="your-connection-string",
    container_name="your-container"
)

# Blob 업로드
blob_mgr.upload_blob("path/to/file.txt", data)

# Blob 다운로드
data = blob_mgr.download_blob("path/to/file.txt")
```

### Log Manager

로깅 및 Application Insights 연동:

```python
from utils.log_manager import logger, log_orch_event

# 일반 로깅
logger.info("Processing started")

# 오케스트레이터 이벤트 로깅
log_orch_event(
    message="Stage completed",
    instance_id=instance_id,
    status="Completed",
    orchestrator="sample_orchestrator",
    document_id=document_id
)
```

### 예외 처리

표준화된 예외 처리:

```python
from utils.exceptions import PipelineError, IndexerProcessError, log_exception

try:
    # 작업 수행
    pass
except IndexerProcessError:
    error_msg = log_exception()
    # 에러 처리
```

## 확장 방법

### 새로운 Activity 추가

1. `activities/` 폴더에 새로운 activity 함수 생성
2. Sub orchestrator에서 해당 activity 호출

### 새로운 Sub Orchestrator 추가

1. `orchestrators/` 폴더에 새로운 sub orchestrator 생성
2. YAML 플랜에 orchestrator_name 추가

### 새로운 플랜 추가

1. `plans/` 폴더에 `{category_code}_orchestrator.yml` 파일 생성
2. Main orchestrator에서 해당 플랜 자동 로딩

## 참고사항

- 이 프로젝트는 범용 skeleton 구조를 제공하며, 특정 비즈니스 로직은 구현하지 않습니다
- 실제 프로젝트에서는 `sample_*` 파일들을 참고하여 필요한 기능을 구현하세요
- 로깅은 Application Insights와 연동되며, `APPLICATIONINSIGHTS_CONNECTION_STRING` 환경 변수가 필요합니다
