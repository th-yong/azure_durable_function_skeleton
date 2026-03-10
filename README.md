# Azure Durable Functions Skeleton


## 프로젝트 목적

이 프로젝트는 **AI 프롬프트 기반으로 빠르게 Azure Durable Functions 프로젝트를 구축**할 수 있도록 돕는 범용 skeleton 구조를 제공합니다. 

### 주요 사용 시나리오

1. **새로운 Durable Functions 프로젝트 시작**: 이 skeleton을 기반으로 AI에게 프롬프트를 제공하여 프로젝트를 빠르게 생성
2. **표준화된 아키텍처**: 3-Tier 구조(Main Orchestrator → Sub Orchestrator → Activity)를 따르는 일관된 프로젝트 구조
3. **인프라 자동화**: Terraform을 통한 Azure 리소스 자동 생성 및 배포

### AI 프롬프트 활용 방법

이 skeleton을 사용하여 새 프로젝트를 생성할 때는 [PROMPT_GUIDE.md](PROMPT_GUIDE.md)를 참고하여 AI에게 제공할 프롬프트를 작성하세요. 자세한 가이드는 해당 문서를 확인해주세요.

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
│   └── sample_activity.py  # 샘플 Activity 함수 (비즈니스 로직 구현 참고용)
├── application/            # 애플리케이션 설정
│   ├── app.py             # Durable Functions 앱 설정 및 재시도 옵션
│   └── env_loader.py      # 환경 변수 로더
├── orchestrators/          # Orchestrator 함수들
│   ├── sample_orchestrator.py        # Main Orchestrator (YAML 플랜 기반 단계 실행)
│   └── sample_loader_orchestrator.py # Sub Orchestrator (Activity 호출)
├── plans/                  # YAML 플랜 파일들
│   └── sample_plan.yml     # 워크플로우 단계 정의 (category_code_orchestrator.yml 형식)
├── scripts/                # 배포·로컬 실행·로그 스크립트
│   ├── deploy-docker.sh   # Azure Docker 배포
│   ├── run-docker-local.sh # 로컬 Docker 테스트
│   ├── show-logs.sh       # Function App 로그 스트리밍
│   └── README.md          # 스크립트 사용법
├── terraform/              # Terraform 인프라 코드
│   ├── main.tf            # Azure 리소스 정의
│   ├── variables.tf       # 입력 변수 정의
│   ├── outputs.tf         # 출력값 정의
│   ├── terraform.tfvars.example  # 예제 변수 파일
│   └── README.md          # Terraform 사용 가이드
├── utils/                  # 유틸리티 모듈
│   ├── blob_manager.py     # Azure Blob Storage 관리
│   ├── exceptions.py       # 표준화된 예외 처리 클래스
│   ├── log_manager.py      # 로깅 관리 (Application Insights 연동)
│   └── template_manager.py # 템플릿 해석 및 플랜 로딩
├── function_app.py         # HTTP 트리거 엔드포인트 (오케스트레이터 시작)
├── host.json               # Azure Functions 호스트 설정
├── local.settings.json     # 로컬 개발 환경 설정
├── .env.sample             # 환경 변수 샘플 파일
├── pyproject.toml          # 프로젝트 의존성
├── PROMPT_GUIDE.md         # AI 프롬프트 가이드
├── DEPLOYMENT.md           # 배포 개요 (Docker 위주)
└── DOCKER_DEPLOYMENT.md    # Docker 배포 상세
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

환경 변수 설정은 **로컬 개발**과 **프로덕션 배포**에서 다르게 관리됩니다.

#### 로컬 개발 환경

로컬 개발 시에는 `.env` 파일을 사용합니다:

1. `.env.sample` 파일을 복사하여 `.env` 파일 생성:
   ```bash
   cp .env.sample .env
   ```

2. `.env` 파일에 실제 값 입력

3. `local.settings.json`은 로컬 개발 시 Azure Functions Core Tools가 사용하는 설정 파일입니다. `.env.sample`을 복사해 `.env`를 만들고, 필요한 값을 채우세요. 로컬 Docker 테스트 시에는 Terraform output으로 값을 채울 수 있습니다 (아래 "로컬 개발" 참고).

환경 변수 이름은 **DURABLE_AZURE_*** 형식을 사용합니다. 샘플은 [.env.sample](.env.sample)을 참고하세요.

#### 프로덕션 배포 환경

프로덕션에서는 **Terraform**이 Function App의 App Settings에 Storage·OpenAI·Search·Application Insights 등을 직접 주입합니다. Key Vault는 사용하지 않습니다. 배포는 Docker만 사용하며 [DEPLOYMENT.md](DEPLOYMENT.md) 및 [DOCKER_DEPLOYMENT.md](DOCKER_DEPLOYMENT.md)를 참고하세요.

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

### 4. Blob Text -> Embedding -> AI Search 샘플 인덱싱

`POST /api/sample-search-index-ingest` 는 `sample_orchestrator`를 시작하고, `plans/search_ingestion_plan.yml` 의 `ingest` 플랜을 통해 `loader -> chunker -> embedder -> uploader` 단계를 순차 실행합니다. 실제 작업은 `processing/speech/text/` 아래의 `.txt` blob을 읽어 슬라이드별 문서로 분리하고, `text-embedding-3-large` 임베딩(3072 차원)을 생성한 뒤 Azure AI Search 인덱스를 생성 또는 업데이트하고 업로드합니다.

```bash
curl -X POST http://localhost:7071/api/sample-search-index-ingest \
  -H "Content-Type: application/json" \
  -d '{
    "blob_prefix": "documents/processing/speech/text/",
    "index_name": "insurance-script-index",
    "create_or_update_index": true,
    "max_files": 20,
    "overwrite_docs": true
  }'
```

시작 응답은 Durable status URL을 포함합니다:

```json
{
  "id": "instance-id",
  "statusQueryGetUri": "http://localhost:7071/runtime/webhooks/durabletask/instances/instance-id?...",
  "sendEventPostUri": "...",
  "terminatePostUri": "...",
  "purgeHistoryDeleteUri": "...",
  "rewindPostUri": "..."
}
```

완료 후 상태 조회 결과의 `output.result` 안에 아래와 같은 요약이 들어갑니다:

```json
{
  "success": true,
  "index_name": "insurance-script-index",
  "listed_blob_count": 42,
  "processed_file_count": 20,
  "created_or_updated_index": true,
  "uploaded_document_count": 187,
  "failed_items": []
}
```

텍스트 포맷은 아래처럼 슬라이드 경계를 `=== 파일명 ===` 형식으로 포함해야 합니다.

```text
=== 스크린샷 2026-02-05 08.56.43.png ===
슬라이드 본문...

=== 스크린샷 2026-02-05 08.58.01.png ===
다음 슬라이드 본문...
```

생성되는 Search 필드는 `chunk_id`, `blob_name`, `source_file`, `folder_name`, `slide_number`, `script_text`, `script_text_vector`, `product_category`, `consultation_stage`, `objection_type`, `tone_style`, `keywords`, `compliance_flags`, `mbti_type` 입니다.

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

### 로컬 실행 방법

**1) Docker로 실행 (권장, Azurite 불필요)**

```bash
./scripts/run-docker-local.sh
```

- 프로젝트 루트에서 실행. `.env`가 있으면 사용하고, 없으면 **terraform output**으로 Storage/OpenAI/Search/Application Insights 값을 채워서 컨테이너를 띄웁니다. `terraform apply` 후 실행하면 Azurite 없이 실제 Azure 리소스로 테스트할 수 있습니다.
- 헬스: `http://localhost:80/api/health`  
  로그: `docker logs -f durable-functions-skeleton-local`

**2) Azure Functions Core Tools로 실행**

```bash
func start
```

- 로컬에서 7071 포트로 실행. `.env` 또는 `local.settings.json`의 Values에 환경 변수를 설정해야 합니다.

### 로컬 스토리지 (Azurite)

`func start` 사용 시 Azurite로 Azure Storage를 에뮬레이션할 수 있습니다:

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

## 인프라 생성 및 배포

### Terraform을 통한 인프라 생성

이 프로젝트는 Terraform을 사용하여 Azure 리소스를 자동으로 생성합니다. 배포는 **Docker만** 사용합니다.

- [terraform/README.md](terraform/README.md): Terraform 사용 가이드  
- [DEPLOYMENT.md](DEPLOYMENT.md): 배포 개요  
- [DOCKER_DEPLOYMENT.md](DOCKER_DEPLOYMENT.md): Docker 배포 상세  
- [scripts/README.md](scripts/README.md): 배포·로컬 실행 스크립트

### 빠른 시작

```bash
uv sync
cd terraform && cp terraform.tfvars.example terraform.tfvars
# terraform.tfvars 편집 후
terraform init && terraform plan && terraform apply

# 로컬 Docker 테스트
./scripts/run-docker-local.sh

# Azure 배포
./scripts/deploy-docker.sh

# 로그 확인
./scripts/show-logs.sh
```

자세한 배포 절차는 [DEPLOYMENT.md](DEPLOYMENT.md)와 [DOCKER_DEPLOYMENT.md](DOCKER_DEPLOYMENT.md)를 참고하세요.

## 이 Skeleton으로 새 프로젝트 생성하기

이 skeleton을 기반으로 새로운 프로젝트를 생성할 때는 다음 단계를 따르세요:

1. **이 skeleton을 복사하거나 포크**
2. **프로젝트 요구사항 정의**: 비즈니스 로직, Activity 함수, Orchestrator 구조 등
3. **AI 프롬프트 작성**: [PROMPT_GUIDE.md](PROMPT_GUIDE.md)를 참고하여 AI에게 제공할 프롬프트 작성
4. **AI와 협업하여 구현**: 프롬프트를 제공하고 AI가 코드를 생성하도록 안내
5. **테스트 및 배포**: 로컬 테스트 후 Terraform으로 인프라 생성 및 배포

자세한 프롬프트 작성 가이드는 [PROMPT_GUIDE.md](PROMPT_GUIDE.md)를 참고하세요.

## 참고사항

- 이 프로젝트는 범용 skeleton 구조를 제공하며, 특정 비즈니스 로직은 구현하지 않습니다
- 실제 프로젝트에서는 `sample_*` 파일들을 참고하여 필요한 기능을 구현하세요
- 로깅은 Application Insights와 연동되며, `APPLICATIONINSIGHTS_CONNECTION_STRING` 환경 변수가 필요합니다
- Terraform을 사용하여 인프라를 생성하면 필요한 Azure 리소스가 자동으로 생성됩니다
