# AI 프롬프트 가이드

이 문서는 Azure Durable Functions Skeleton을 기반으로 새로운 프로젝트를 생성할 때 AI에게 제공할 프롬프트 작성 가이드를 제공합니다.

## 프롬프트 작성 원칙

1. **명확한 목적 제시**: 프로젝트의 목적과 요구사항을 명확히 설명
2. **구조적 정보 제공**: 아키텍처, 워크플로우, 데이터 흐름 등을 구체적으로 설명
3. **기존 코드 참조**: skeleton의 구조와 패턴을 따르도록 명시
4. **단계별 접근**: 복잡한 프로젝트는 단계별로 나누어 프롬프트 제공

## 필수 포함 정보

### 1. 프로젝트 개요
- 프로젝트 목적
- 주요 기능
- 입력/출력 데이터 형식

### 2. 워크플로우 정의
- 처리 단계 (예: Loader → Chunker → Embedder → Uploader)
- 각 단계의 역할
- 단계 간 데이터 전달 방식

### 3. Activity 함수 설계
- 각 Activity의 입력/출력
- 비즈니스 로직 요구사항
- 에러 처리 방식

### 4. Orchestrator 구조
- Main Orchestrator의 역할
- Sub Orchestrator 필요 여부
- YAML 플랜 구조

### 5. 구조 제약사항
- HTTP trigger는 orchestration 시작만 담당
- 메인 흐름은 `sample_orchestrator.py` 패턴 재사용
- 단계 정의는 `plans/{category_code}_plan.yml` 또는 `plans/{category_code}_orchestrator.yml`
- 실제 비즈니스 로직은 `activities/` 와 `utils/` 로 분리
- HTTP trigger나 orchestrator 안에 외부 API 호출, Blob 처리, 변환 로직을 직접 넣지 않음

## 반드시 명시할 구조 규칙

AI가 한 번에 제대로 이해하게 하려면 아래 문장을 프롬프트에 그대로 넣는 것이 가장 효과적입니다.

```text
반드시 이 레포의 skeleton 구조를 따라 구현하세요.

- HTTP trigger는 orchestration start만 담당하세요.
- 메인 오케스트레이터는 기존 sample_orchestrator 패턴을 따르세요.
- 실행 단계는 YAML plan으로 정의하세요.
- 각 stage는 sub orchestrator 1개를 호출하세요.
- 실제 비즈니스 로직은 activity 또는 utils 서비스에 두세요.
- HTTP trigger나 orchestrator 안에 비즈니스 로직을 직접 넣지 마세요.
- 단계 간 데이터 전달은 YAML 템플릿 플레이스홀더로 연결하세요.
```

## 프롬프트 템플릿

### 기본 템플릿

```
이 Azure Durable Functions Skeleton 프로젝트를 기반으로 새로운 프로젝트를 생성해주세요.

반드시 이 레포의 skeleton 구조를 따라 구현해주세요.
- HTTP trigger는 orchestration start만 담당
- Main orchestration은 sample_orchestrator 패턴 사용
- 단계 실행은 YAML plan 기반
- 각 stage는 sub orchestrator 1개 + activity 1개(또는 activity 집합) 구조
- 실제 비즈니스 로직은 utils/ 와 activities/ 에 배치
- HTTP trigger나 orchestrator에 비즈니스 로직 직접 구현 금지

## 프로젝트 개요
[프로젝트 목적과 주요 기능 설명]

## 워크플로우
1. [단계 1 이름]: [설명]
2. [단계 2 이름]: [설명]
3. [단계 3 이름]: [설명]

## Activity 함수
- [activity_name]: [기능 설명]
  - 입력: [입력 형식]
  - 출력: [출력 형식]
  - 비즈니스 로직: [로직 설명]

## Orchestrator 구조
- Main Orchestrator: [역할 설명]
- Sub Orchestrators: [필요한 sub orchestrator 목록]

## YAML 플랜
[플랜 구조 예시]

## 구현 산출물
- 수정할 기존 파일
- 추가할 activities
- 추가할 sub orchestrators
- 추가할 utils 서비스
- 추가할 YAML plan 파일
- HTTP 요청/응답 예시
- 로컬 Docker 검증 방법

기존 skeleton의 구조와 패턴을 따르면서 위 요구사항에 맞게 구현해주세요.
```

## 프롬프트 예시

### 예시 1: 문서 처리 파이프라인

```
이 Azure Durable Functions Skeleton 프로젝트를 기반으로 PDF 문서 처리 파이프라인을 생성해주세요.

반드시 아래 구조를 따르세요.
- HTTP trigger는 orchestration start만 담당하세요.
- Main orchestrator는 sample_orchestrator를 사용하세요.
- YAML plan에서 loader -> chunker -> embedder -> uploader 단계를 정의하세요.
- 각 stage는 sub orchestrator를 통해 activity를 호출하세요.
- 실제 PDF 처리, 청킹, 임베딩, Search 업로드 로직은 activity/utils에 두세요.

## 프로젝트 개요
PDF 문서를 받아서 텍스트를 추출하고, 청크로 나누고, 임베딩을 생성한 후 Azure AI Search에 인덱싱하는 파이프라인입니다.

## 워크플로우
1. Loader: PDF 파일을 Blob Storage에서 다운로드하고 텍스트 추출
2. Chunker: 추출된 텍스트를 의미 있는 청크로 분할
3. Embedder: 각 청크에 대해 임베딩 벡터 생성
4. Indexer: 청크와 임베딩을 Azure AI Search에 업로드

## Activity 함수
- pdf_loader_activity:
  - 입력: { "file_path": "documents/sample.pdf", "document_id": "doc-123" }
  - 출력: { "success": true, "result": { "extracted_text": "...", "metadata": {...} } }
  - 비즈니스 로직: PyPDF2 또는 pdfplumber를 사용하여 PDF 텍스트 추출

- text_chunker_activity:
  - 입력: { "text": "...", "chunk_size": 1000, "chunk_overlap": 200 }
  - 출력: { "success": true, "result": { "chunks": [...] } }
  - 비즈니스 로직: 텍스트를 지정된 크기의 청크로 분할

- embedding_activity:
  - 입력: { "chunks": [...], "model": "text-embedding-ada-002" }
  - 출력: { "success": true, "result": { "embeddings": [...] } }
  - 비즈니스 로직: Azure OpenAI를 사용하여 임베딩 생성

- search_indexer_activity:
  - 입력: { "chunks": [...], "embeddings": [...], "index_name": "documents" }
  - 출력: { "success": true, "result": { "indexed_count": 10 } }
  - 비즈니스 로직: Azure AI Search에 문서 인덱싱

## Orchestrator 구조
- Main Orchestrator: sample_orchestrator 패턴 재사용
  - category_code = pdf_processor
  - file_extension = pdf
  - YAML 플랜을 읽어서 단계별로 sub orchestrator 호출
  
- Sub Orchestrators:
  - pdf_loader_orchestrator: pdf_loader_activity 호출
  - text_chunker_orchestrator: text_chunker_activity 호출
  - embedding_orchestrator: embedding_activity 호출
  - search_indexer_orchestrator: search_indexer_activity 호출

## YAML 플랜 (plans/pdf_processor_plan.yml)
```yaml
pdf:
  loader:
    orchestrator_name: pdf_loader_orchestrator
    orchestrator_input:
      file_path: "{file_path.pdf}"
  
  chunker:
    orchestrator_name: text_chunker_orchestrator
    orchestrator_input:
      text: "{loader.result.extracted_text}"
      chunk_size: 1000
      chunk_overlap: 200
  
  embedder:
    orchestrator_name: embedding_orchestrator
    orchestrator_input:
      chunks: "{chunker.result.chunks}"
  
  indexer:
    orchestrator_name: search_indexer_orchestrator
    orchestrator_input:
      chunks: "{chunker.result.chunks}"
      embeddings: "{embedder.result.embeddings}"
```

기존 skeleton의 구조와 패턴을 따르면서 위 요구사항에 맞게 구현해주세요.
- activities/ 폴더에 activity 함수 생성
- orchestrators/ 폴더에 orchestrator 함수 생성
- plans/ 폴더에 YAML 플랜 생성
- utils/ 폴더의 기존 유틸리티 활용 (blob_manager, log_manager 등)
- HTTP 시작 엔드포인트는 sample_orchestrator를 시작하도록 구현
```

### 예시 2: 4단계 Search Ingestion 파이프라인

```text
이 레포의 skeleton 구조를 따라 새로운 Search Ingestion Durable Functions 파이프라인을 생성해주세요.

구조 요구사항:
- HTTP trigger는 orchestration 시작만 담당
- sample_orchestrator가 YAML plan을 읽어 stage를 실행
- stage는 loader -> chunker -> embedder -> uploader
- 각 stage는 sub orchestrator와 activity로 분리
- Blob listing/download, 파싱, 임베딩 생성, Search 업로드는 utils 서비스와 activity에서 처리

내 프로젝트 요구사항:
- 목적: [여기에 목적]
- 입력: [Blob/HTTP/Queue]
- 단계: [loader -> parser -> enricher -> uploader]
- 외부 연동: [OpenAI/Search/DB/API]
- 최종 출력: [저장 위치/응답 형식]
```

### 예시 2: 이미지 처리 파이프라인

```
이 Azure Durable Functions Skeleton 프로젝트를 기반으로 이미지 처리 파이프라인을 생성해주세요.

## 프로젝트 개요
이미지 파일을 받아서 리사이즈, 포맷 변환, 썸네일 생성, 메타데이터 추출을 수행하는 파이프라인입니다.

## 워크플로우
1. Image Loader: 이미지 파일 다운로드 및 검증
2. Image Processor: 이미지 리사이즈 및 포맷 변환
3. Thumbnail Generator: 썸네일 생성
4. Metadata Extractor: 이미지 메타데이터 추출

## Activity 함수
- image_loader_activity:
  - 입력: { "file_path": "images/photo.jpg", "document_id": "img-123" }
  - 출력: { "success": true, "result": { "image_data": bytes, "format": "JPEG" } }
  - 비즈니스 로직: Blob Storage에서 이미지 다운로드 및 형식 검증

- image_processor_activity:
  - 입력: { "image_data": bytes, "target_size": [1920, 1080], "target_format": "PNG" }
  - 출력: { "success": true, "result": { "processed_image_path": "..." } }
  - 비즈니스 로직: PIL/Pillow를 사용하여 이미지 처리

- thumbnail_generator_activity:
  - 입력: { "image_path": "...", "thumbnail_size": [200, 200] }
  - 출력: { "success": true, "result": { "thumbnail_path": "..." } }
  - 비즈니스 로직: 썸네일 생성 및 Blob Storage에 저장

- metadata_extractor_activity:
  - 입력: { "image_path": "..." }
  - 출력: { "success": true, "result": { "width": 1920, "height": 1080, "format": "PNG", ... } }
  - 비즈니스 로직: 이미지 메타데이터 추출

## Orchestrator 구조
- Main Orchestrator: image_processor_orchestrator
- Sub Orchestrators: 각 단계별 orchestrator

## YAML 플랜
[플랜 구조 정의]

기존 skeleton의 구조와 패턴을 따르면서 구현해주세요.
```

## 단계별 프롬프트 전략

복잡한 프로젝트의 경우 단계별로 나누어 프롬프트를 제공하는 것이 효과적입니다.

### 1단계: 프로젝트 구조 설정

```
이 skeleton 프로젝트를 기반으로 [프로젝트명] 프로젝트의 기본 구조를 설정해주세요.

- 프로젝트 이름 변경
- 필요한 디렉토리 구조 확인
- 기본 설정 파일 업데이트
```

### 2단계: Activity 함수 구현

```
[프로젝트명] 프로젝트에 다음 Activity 함수를 구현해주세요:

1. [activity_name]: [기능 설명]
   - 입력 형식: [JSON 예시]
   - 출력 형식: [JSON 예시]
   - 구현 요구사항: [상세 설명]

기존 sample_activity.py를 참고하여 동일한 구조로 구현해주세요.
```

### 3단계: Orchestrator 구현

```
[프로젝트명] 프로젝트에 다음 Orchestrator를 구현해주세요:

- Main Orchestrator:
  - 기존 sample_orchestrator를 재사용하거나 동일 패턴으로 구현
  - category_code: [값]
  - file_extension: [값]
  - YAML 플랜 파일: [파일명]

- Sub Orchestrator: [이름]
  - 역할: [설명]
  - 호출하는 Activity: [activity 이름]

기존 sample_orchestrator.py와 sample_loader_orchestrator.py를 참고하여 구현해주세요.
```

### 4단계: YAML 플랜 작성

```
[프로젝트명] 프로젝트의 YAML 플랜을 작성해주세요.

워크플로우:
1. [단계 1] → [단계 2] → [단계 3]

각 단계의 입력은 이전 단계의 결과를 참조하도록 템플릿 플레이스홀더를 사용해주세요.
플레이스홀더는 stage 결과 기준으로 `{loader.result.xxx}` 형태를 우선 사용해주세요.
기존 sample_plan.yml 패턴을 참고하여 작성해주세요.
```

### 5단계: HTTP 트리거 구현

```
[프로젝트명] 프로젝트에 HTTP 트리거를 추가해주세요.

- 엔드포인트: /api/start-[orchestrator-name]
- 입력 형식: [JSON 예시]
- Main Orchestrator 호출: sample_orchestrator
- category_code / file_extension을 통해 YAML 플랜을 선택
- 직접 비즈니스 로직 실행 금지

기존 function_app.py를 참고하여 구현해주세요.
```

## 효과적인 프롬프트 작성 팁

### 1. 구체적인 예시 제공
- 입력/출력 데이터의 실제 예시 포함
- 에러 케이스 설명

### 2. 기존 코드 참조 명시
- "기존 sample_activity.py를 참고하여..."
- "utils/blob_manager.py의 BlobStorageManager 클래스 활용"
- "sample_orchestrator.py + YAML plan 구조를 그대로 따를 것"
- "loader -> chunker -> embedder -> uploader 처럼 stage를 분리할 것"

### 3. 제약사항 명시
- "Python 표준 라이브러리만 사용"
- "Azure SDK만 사용하여 구현"

### 4. 테스트 요구사항 포함
- "로컬에서 테스트 가능하도록 구현"
- "에러 처리 및 로깅 포함"

## 주의사항

1. **한 번에 너무 많은 요구사항 제시하지 않기**: 단계별로 나누어 프롬프트 제공
2. **모호한 표현 피하기**: "좋은 코드", "효율적인" 같은 표현 대신 구체적인 요구사항 제시
3. **기존 구조 준수**: skeleton의 구조와 패턴을 따르도록 명시
4. **에러 처리 명시**: 예외 상황에 대한 처리 방법 명시

## 추가 리소스

프롬프트 작성 시 참고할 수 있는 정보:
- [README.md](README.md): 프로젝트 구조 및 사용법
- [DEPLOYMENT.md](DEPLOYMENT.md): 배포 가이드
- [function_app.py](function_app.py): HTTP trigger 작성 방식
- [orchestrators/sample_orchestrator.py](orchestrators/sample_orchestrator.py): 메인 orchestration 패턴
- [utils/template_manager.py](utils/template_manager.py): 템플릿 플레이스홀더 규칙
- 기존 sample 파일들: activities/, orchestrators/, plans/ 디렉토리
