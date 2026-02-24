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
- 처리 단계 (Loader → Chunker → Embedder 등)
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

## 프롬프트 템플릿

### 기본 템플릿

```
이 Azure Durable Functions Skeleton 프로젝트를 기반으로 새로운 프로젝트를 생성해주세요.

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

기존 skeleton의 구조와 패턴을 따르면서 위 요구사항에 맞게 구현해주세요.
```

## 프롬프트 예시

### 예시 1: 문서 처리 파이프라인

```
이 Azure Durable Functions Skeleton 프로젝트를 기반으로 PDF 문서 처리 파이프라인을 생성해주세요.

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
- Main Orchestrator: pdf_processor_orchestrator
  - YAML 플랜을 읽어서 단계별로 sub orchestrator 호출
  
- Sub Orchestrators:
  - pdf_loader_orchestrator: pdf_loader_activity 호출
  - text_chunker_orchestrator: text_chunker_activity 호출
  - embedding_orchestrator: embedding_activity 호출
  - search_indexer_orchestrator: search_indexer_activity 호출

## YAML 플랜 (plans/pdf_processor_orchestrator.yml)
```yaml
pdf:
  loader:
    orchestrator_name: pdf_loader_orchestrator
    orchestrator_input:
      file_path: "{file_path.pdf}"
  
  chunker:
    orchestrator_name: text_chunker_orchestrator
    orchestrator_input:
      text: "{loader.result.result.extracted_text}"
      chunk_size: 1000
      chunk_overlap: 200
  
  embedder:
    orchestrator_name: embedding_orchestrator
    orchestrator_input:
      chunks: "{chunker.result.result.chunks}"
  
  indexer:
    orchestrator_name: search_indexer_orchestrator
    orchestrator_input:
      chunks: "{chunker.result.result.chunks}"
      embeddings: "{embedder.result.result.embeddings}"
```

기존 skeleton의 구조와 패턴을 따르면서 위 요구사항에 맞게 구현해주세요.
- activities/ 폴더에 activity 함수 생성
- orchestrators/ 폴더에 orchestrator 함수 생성
- plans/ 폴더에 YAML 플랜 생성
- utils/ 폴더의 기존 유틸리티 활용 (blob_manager, log_manager 등)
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

- Main Orchestrator: [이름]
  - 역할: [설명]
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
기존 sample_plan.yml을 참고하여 작성해주세요.
```

### 5단계: HTTP 트리거 구현

```
[프로젝트명] 프로젝트에 HTTP 트리거를 추가해주세요.

- 엔드포인트: /api/start-[orchestrator-name]
- 입력 형식: [JSON 예시]
- Main Orchestrator 호출: [orchestrator 이름]

기존 function_app.py를 참고하여 구현해주세요.
```

## 효과적인 프롬프트 작성 팁

### 1. 구체적인 예시 제공
- 입력/출력 데이터의 실제 예시 포함
- 에러 케이스 설명

### 2. 기존 코드 참조 명시
- "기존 sample_activity.py를 참고하여..."
- "utils/blob_manager.py의 BlobStorageManager 클래스 활용"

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
- 기존 sample 파일들: activities/, orchestrators/, plans/ 디렉토리

