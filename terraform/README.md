# Terraform 인프라

이 디렉터리는 Azure Durable Functions Skeleton 프로젝트에 필요한 Azure 리소스를 Terraform으로 **기존 리소스 그룹 안에** 생성합니다. 리소스 그룹은 만들지 않고, `resource_group_name` 변수로 지정한 기존 RG를 사용합니다.

## 생성되는 리소스

| 리소스 | 설명 |
|--------|------|
| Storage Account | Durable Functions 상태 + Blob (컨테이너 `documents`) |
| Application Insights + Log Analytics | 로그/메트릭 |
| Azure Container Registry (ACR) | Docker 이미지 저장소 |
| App Service Plan (Elastic Premium EP1) | Linux Docker 호스팅 |
| Function App | Linux Function App (ACR 이미지 사용, Managed Identity로 ACR Pull, VNet 통합) |
| VNet + 서브넷 | Function App VNet 통합용 (아웃바운드가 서브넷으로 나가 Storage 접근) |
| Key Vault | Function App 민감 환경변수 저장/참조 |
| Azure AI Search | 항상 생성 (Function App 환경변수 자동 주입) |
| Azure OpenAI | *(선택)* `create_openai = true` 시 Cognitive Services OpenAI + 채팅/임베딩 배포 생성 |

**리소스 그룹**: 생성하지 않음. `resource_group_name` 에 지정한 기존 리소스 그룹에 위 리소스들이 배포됩니다.

## 모듈 구조

- `modules/network`: VNet + Function App 통합 서브넷 + Private Endpoint 전용 서브넷
- `modules/storage`: Storage Account + Blob 컨테이너
- `modules/monitoring`: Log Analytics + Application Insights
- `modules/key_vault`: 환경변수 비밀 저장(Key Vault Secret)
- `modules/search`: Azure AI Search
- `modules/openai`: (옵션) Azure OpenAI + 배포
- `modules/acr`: Azure Container Registry
- `modules/compute`: App Service Plan
- `modules/function_app`: Linux Function App + VNet 통합 + AcrPull 역할 할당

루트에는 모듈 조합과 `azurerm_storage_account_network_rules.storage_lockdown`(Function App/VNet 통합 이후 적용)만 남겨 두었습니다.

## 인프라 다이어그램

![Terraform Infrastructure](./infra.arch.rg.detail.svg)

## 사전 요구사항

- [Terraform](https://www.terraform.io/downloads) >= 1.0
- [Azure CLI](https://docs.microsoft.com/cli/azure/install-azure-cli) 로그인 완료 (`az login`)
- **기존 리소스 그룹**: `resource_group_name` 에 넣을 리소스 그룹이 미리 존재해야 하며, 해당 RG에 리소스를 만들 수 있는 권한이 있어야 합니다.

## 사용 방법

### 1. 변수 파일 준비

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# terraform.tfvars 에서 다음을 수정:
#   - resource_group_name: 사용할 기존 리소스 그룹 이름
#   - acr_name: 전역 고유, 5–50자 영숫자
```

### 2. 초기화 및 적용

```bash
terraform init
terraform plan   # 변경 사항 확인
terraform apply  # 실행 (yes 입력 또는 -auto-approve)
```

### 3. 출력값 활용

- **Docker 배포**: `../scripts/deploy-docker.sh` 가 `terraform output` 으로 ACR/Function App 이름을 읽습니다.
- **로컬 Docker 테스트**: `../scripts/run-docker-local.sh` 가 Storage/OpenAI/Search/Application Insights 값을 `terraform output` 으로 채웁니다.

주요 출력 예시:

```bash
terraform output -raw function_app_name
terraform output -raw acr_login_server
terraform output -raw storage_account_connection_string   # sensitive
terraform output -raw application_insights_connection_string  # sensitive
```

## 변수 요약

- **resource_group_name**: 기존 리소스 그룹 이름. Terraform은 이 RG를 생성하지 않고, 여기에 리소스만 배포합니다.
- **acr_name** (필수): ACR 이름. 전역 고유, 5–50자 영숫자.
- **storage_allowed_ip_ranges** / **storage_virtual_network_subnet_ids**: Storage 네트워크 허용 목록(IP CIDR / VNet 서브넷 ID)입니다.
- **storage_allow_all_for_bootstrap**: `true`면 Storage 허용 목록에 Azure 광역 IP 대역(20/40/52.0.0.0/8)을 추가합니다. 현재 구성은 Storage 네트워크 잠금을 Function App 생성 이후에 적용하므로, 보통 `false` 기본값으로 한 번의 `apply`로 배포 가능합니다.
- **storage_allow_app_service_cidrs**: bootstrap 대신 IP 대역으로 플랫폼을 허용할 때 사용 (리전별 App Service 대역).
- **VNet**: Function App은 전용 서브넷에 VNet 통합되며, `storage_allow_all_for_bootstrap=false` 일 때 해당 서브넷이 Storage 허용 목록에 포함됩니다.
- **Key Vault**: 민감 환경변수(`AzureWebJobsStorage`, `DURABLE_AZURE_BLOB_CONN_STR`, `DURABLE_AZURE_SEARCH_CREDENTIAL`, `DURABLE_AZURE_OPENAI_CREDENTIAL`)는 Key Vault Secret으로 저장되고 App Settings에는 `@Microsoft.KeyVault(SecretUri=...)` 참조로 주입됩니다.
  - 기본값은 `key_vault_public_network_access_enabled = false` 입니다(조직 정책 준수).
  - Key Vault Private Endpoint + `privatelink.vaultcore.azure.net` Private DNS Zone이 자동 구성됩니다.
- **create_openai**: `true` 면 Azure OpenAI 계정 + 채팅/임베딩 배포를 Terraform으로 생성합니다. (모델/배포명은 `openai_*` 변수로 지정)
- **openai_chat_deployment_sku**: 채팅 배포 SKU. `GlobalStandard`(기본) 사용 시 koreacentral 포함 전 리전에서 pay-per-token 배포 생성 (Deployments API 2024-10-01).

자세한 변수는 `variables.tf` 를 참고하세요.

## 주의사항 (구독 정책 / 지역)

- **Storage 403 (RequestDisallowedByPolicy)**: “Public Network Access 시 특정 VNet/IP만 허용” 정책이 있으면, `storage_allowed_ip_ranges` 또는 `storage_virtual_network_subnet_ids`를 반드시 설정하세요. (예: 사무실 공인 IP CIDR 또는 Function App이 속한 VNet 서브넷 ID)
- **OpenAI 배포**: 채팅 배포는 **azapi**로 Deployments API `2024-10-01`을 사용하며, SKU `GlobalStandard`로 생성해 koreacentral 등 전 리전에서 동작합니다.

## 참고

- 배포 절차 전체: 프로젝트 루트 [DEPLOYMENT.md](../DEPLOYMENT.md), [DOCKER_DEPLOYMENT.md](../DOCKER_DEPLOYMENT.md)
- Docker 한 번에 배포: `../scripts/deploy-docker.sh`
