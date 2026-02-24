# Terraform 인프라 설정 가이드

이 디렉토리에는 Azure Durable Functions 프로젝트에 필요한 Azure 리소스를 생성하는 Terraform 코드가 포함되어 있습니다.

## 생성되는 리소스

다음 Azure 리소스들이 자동으로 생성됩니다:

- **Storage Account**: Function App 및 Durable Functions 상태 저장용 (기존 RG 사용)
- **App Service Plan**: Elastic Premium (EP1) - 커스텀 컨테이너 배포용
- **Function App**: Docker 컨테이너 기반 (ACR 이미지)
- **Application Insights**: 모니터링 및 로깅
- **Log Analytics Workspace**: Application Insights 백엔드
- **Azure AI Search**: 문서 검색 인덱싱용
- **Azure OpenAI**: Cognitive Services 계정 + 임베딩/채팅 모델 배포
- **Azure Container Registry (ACR)**: Docker 이미지 저장
- **Managed Identity**: Function App에서 ACR 풀 및 기타 리소스 접근용

## 사전 요구사항

1. **Azure CLI 설치 및 로그인**
   ```bash
   az login
   az account set --subscription <your-subscription-id>
   ```

2. **Terraform 설치**
   - [Terraform 공식 사이트](https://www.terraform.io/downloads)에서 다운로드
   - 또는 Homebrew 사용: `brew install terraform`

3. **Azure 구독 권한**
   - 리소스 그룹 생성 권한
   - 리소스 생성 권한 (Contributor 역할 이상)

## 사용 방법

### 1. 변수 파일 설정

```bash
cp terraform.tfvars.example terraform.tfvars
```

`terraform.tfvars` 파일을 열어 다음 항목을 수정하세요:

- **resource_group_name**: 사용할 기존 Resource Group 이름
- **storage_account_name**: 전역적으로 고유한 이름 (소문자, 숫자만, 3-24자)
- **function_app_name**: 전역적으로 고유한 이름 (소문자, 숫자, 하이픈만)
- **search_service_name**: Azure AI Search 서비스 이름 (전역 고유)
- **openai_account_name**: Azure OpenAI 계정 이름 (전역 고유, 3-24자)
- **acr_name**: Azure Container Registry 이름 (전역 고유, 5-50자 영숫자)
- **location**: Azure 리전 (예: "koreacentral", "koreasouth", "eastus")
- **storage_allowed_ip_ranges**: Storage 방화벽 허용 IP (Function App 아웃바운드 IP + 로컬 Docker 테스트용)

### 2. Terraform 초기화

```bash
terraform init
```

이 명령은 필요한 Terraform 프로바이더를 다운로드합니다.

### 3. 실행 계획 확인

```bash
terraform plan
```

이 명령은 생성될 리소스를 미리 보여줍니다. 변경 사항을 검토하세요.

### 4. 리소스 생성

```bash
terraform apply
```

확인을 요청하면 `yes`를 입력하세요. 리소스 생성에는 몇 분이 소요될 수 있습니다.

### 5. 출력 값 확인

리소스 생성 후 다음 명령으로 출력 값을 확인할 수 있습니다:

```bash
terraform output
```

중요한 출력 값:
- `function_app_url`: Function App URL
- `storage_account_connection_string`: Storage 연결 문자열
- `application_insights_connection_string`: Application Insights 연결 문자열
- `openai_endpoint`, `openai_primary_key`: Azure OpenAI 엔드포인트 및 키
- `search_endpoint`, `search_admin_key`: Azure AI Search 엔드포인트 및 키
- `docker_image_full`: ACR에 배포할 Docker 이미지 전체 경로

### 6. Storage 방화벽 정책(구독 정책) 준수

구독에 **"Public Network Access 허용 시 반드시 선택 네트워크(VNet/IP)로 제한"** 정책이 있으면, Storage는 `default_action = "Deny"`이고 `storage_allowed_ip_ranges`에 Function App 아웃바운드 IP를 넣어야 합니다.

**방법 (2단계):**

1. **1차 apply**  
   `terraform.tfvars.example`의 `storage_allowed_ip_ranges`(Function App 대역)로 한 번 적용해 Function App을 만듭니다.

2. **아웃바운드 IP 확인 후 tfvars 수정**
   ```bash
   terraform output function_app_outbound_ip_list
   ```
   출력된 IP 목록을 복사해 `terraform.tfvars`의 `storage_allowed_ip_ranges`에 추가합니다.

3. **로컬 Docker 테스트 시**  
   `./scripts/run-docker-local.sh`로 로컬에서 Docker 실행 시 Blob 접근이 필요하면:
   - 호스트 IP: `curl ifconfig.me`
   - Docker 컨테이너 IP: `docker exec <컨테이너명> curl ifconfig.me`
   위 두 IP를 `storage_allowed_ip_ranges`에 추가합니다.

4. **2차 apply**
   ```bash
   terraform apply
   ```

## App Settings

Function App의 App Settings(환경변수)는 Terraform에서 자동으로 설정됩니다. Storage, Blob, AI Search, OpenAI, Application Insights 연결 정보가 모두 주입됩니다. 별도 시크릿 설정은 필요 없습니다.

## 리소스 삭제

모든 리소스를 삭제하려면:

```bash
terraform destroy
```

**주의**: 이 명령은 모든 리소스를 영구적으로 삭제합니다. 확인을 요청하면 `yes`를 입력하세요.

## 변수 설명

### 필수 변수

- `resource_group_name`: 사용할 기존 Resource Group 이름
- `location`: Azure 리전
- `storage_account_name`: Storage Account 이름 (전역 고유)
- `function_app_name`: Function App 이름 (전역 고유)
- `search_service_name`: Azure AI Search 서비스 이름 (전역 고유)
- `openai_account_name`: Azure OpenAI 계정 이름 (전역 고유)

### 선택 변수

- `app_service_plan_name`: App Service Plan 이름 (기본값: "asp-durable-functions-skeleton")
- `application_insights_name`: Application Insights 이름 (기본값: "appi-durable-functions-skeleton")
- `log_analytics_workspace_name`: Log Analytics Workspace 이름 (기본값: "law-durable-functions-skeleton")
- `acr_name`: Azure Container Registry 이름 (기본값: "acrdurablefuncskel")
- `storage_allowed_ip_ranges`: Storage 방화벽 허용 IP 목록 (default_action=Deny일 때)
- `openai_embedding_deployment`, `openai_chat_deployment`: OpenAI 배포 이름
- `openai_embedding_model`, `openai_chat_model`: OpenAI 모델 이름
- `tags`: 리소스 태그

## 문제 해결

### 이름 충돌 오류

Storage Account, Function App, Search, OpenAI, ACR 이름이 이미 사용 중인 경우:
- `terraform.tfvars`에서 고유한 이름으로 변경
- Azure Portal에서 사용 가능한 이름 확인

### 권한 오류

리소스 생성 권한이 없는 경우:
- Azure 구독의 Contributor 역할 확인
- 구독 관리자에게 권한 요청

### Terraform 상태 파일

`.terraform/` 디렉토리와 `terraform.tfstate` 파일은 Git에 커밋하지 마세요.
이 파일들은 `.gitignore`에 포함되어 있습니다.

## 다음 단계

인프라 생성이 완료되면:

- **Docker 배포**: [DOCKER_DEPLOYMENT.md](../DOCKER_DEPLOYMENT.md) 참고
- **로컬 Docker 테스트**: `./scripts/run-docker-local.sh` 실행 (terraform output에서 환경변수 자동 주입)

