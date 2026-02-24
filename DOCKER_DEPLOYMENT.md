# Docker / ACR 배포 가이드

Function App을 Docker 이미지로 빌드해 Azure Container Registry(ACR)에 올리고, 해당 이미지를 사용하도록 연결하는 방법입니다.  
이미지가 커지거나 빌드 환경을 고정하고 싶을 때 유리합니다.

## 요약

- **Terraform**: ACR 생성, App Service Plan을 **Elastic Premium (EP1)** 로 설정, Function App을 **컨테이너 이미지**로 배포
- **이미지**: 프로젝트 루트의 `Dockerfile`로 빌드 → ACR에 푸시
- **인증**: Function App Managed Identity에 ACR **AcrPull** 부여 (비밀 없이 풀)
- **한 번에 배포**: `./scripts/deploy-docker.sh`로 빌드·ACR 푸시·**linux_fx_version 설정**·재시작을 한 번에 수행

## 사전 요구사항

- Docker (로컬 또는 CI)
- Azure CLI (`az login` 완료)
- Terraform (인프라 적용용)
- `terraform apply` 완료 후 ACR·Function App 존재

## 1. Terraform 적용 (최초 또는 인프라 변경 시)

컨테이너 배포로 전환하면 **App Service Plan이 Y1(Consumption) → EP1(Elastic Premium)** 로 바뀝니다.  
기존에 코드 배포(zip)로 쓰던 Function App이 있다면, Plan 변경으로 인해 리소스가 다시 생성될 수 있습니다.

```bash
cd terraform
terraform init
terraform plan   # ACR 생성, Plan EP1, Function App 컨테이너 설정 확인
terraform apply
```

`terraform.tfvars`에 다음이 있는지 확인합니다.

- `acr_name`: ACR 이름 (전역 고유, 5–50자 영숫자)
- `docker_image_name`: 이미지 리포지토리 이름 (기본 `durable-functions-skeleton`)
- `docker_image_tag`: 태그 (기본 `latest`)

적용 후 출력에서 다음을 확인합니다.

```bash
terraform output acr_login_server   # 예: acrxxx.azurecr.io
terraform output docker_image_full  # 예: acrxxx.azurecr.io/durable-functions-skeleton:latest
```

## 2. Docker 이미지 빌드

프로젝트 **루트**에서 실행합니다.

```bash
# 프로젝트 루트
cd /path/to/azure_durable_function_skeleton

# requirements.txt 생성 (uv 사용 시)
uv export --no-dev --no-hashes -o requirements.txt

# 로컬 이미지 빌드
docker build -t durable-functions-skeleton:latest .
```

### 로컬에서 Docker 동작 확인 (Azurite 불필요)

배포 전에 같은 이미지가 로컬에서 정상 기동하는지 확인하려면:

```bash
./scripts/run-docker-local.sh
```

- 이미지 빌드(`--platform linux/amd64`) 후 컨테이너를 띄우고, `http://localhost:80/api/health` 로 헬스체크합니다.
- **Storage**: `.env`에 값이 없으면 **terraform output**으로 Azure Storage 연결 문자열을 가져와 사용합니다. **Azurite를 켤 필요 없이** `terraform apply`만 되어 있으면 로컬 Docker가 같은 Storage 계정을 사용합니다. `.env`에 값을 넣으면 그대로 사용합니다.
- 로그: `docker logs -f durable-functions-skeleton-local`  
  중지: `docker stop durable-functions-skeleton-local`

## 3. ACR에 푸시

### 방법 A: Azure CLI로 ACR 로그인 후 docker push

```bash
# ACR 이름 (terraform output 또는 tfvars와 동일하게)
ACR_NAME=$(cd terraform && terraform output -raw acr_name)
ACR_SERVER=$(cd terraform && terraform output -raw acr_login_server)

# ACR 로그인
az acr login --name $ACR_NAME

# 태그 및 푸시
docker tag durable-functions-skeleton:latest $ACR_SERVER/durable-functions-skeleton:latest
docker push $ACR_SERVER/durable-functions-skeleton:latest
```

### 방법 B: ACR에서 직접 빌드 (로컬 Docker 없이)

```bash
ACR_NAME=$(cd terraform && terraform output -raw acr_name)

# 프로젝트 루트에서 실행 (이미지를 ACR이 빌드 후 저장)
az acr build --registry $ACR_NAME \
  --image durable-functions-skeleton:latest .
```

## 4. Function App 반영

이미지를 새로 푸시했으면 Function App을 재시작하면 됩니다.  
Terraform에서 이미 `linux_fx_version`으로 같은 이미지 주소를 쓰고 있으므로, 재시작만 하면 새 이미지를 풀합니다.

```bash
FUNCTION_APP_NAME=$(cd terraform && terraform output -raw function_app_name)
RG=$(cd terraform && terraform output -raw resource_group_name)

az functionapp restart --name $FUNCTION_APP_NAME --resource-group $RG
```

태그를 바꾼 경우(예: `v1.0.1`)에는 Terraform 변수 `docker_image_tag`를 `v1.0.1`로 바꾼 뒤 `terraform apply` 하거나, Azure CLI로 컨테이너 설정만 변경할 수 있습니다.

```bash
az functionapp config container set \
  --name $FUNCTION_APP_NAME \
  --resource-group $RG \
  --docker-custom-image-name $ACR_SERVER/durable-functions-skeleton:v1.0.1
```

## 5. 한 번에 실행 (스크립트)

`./scripts/deploy-docker.sh` 한 번으로 **빌드 → ACR 푸시 → Function App 컨테이너 설정(linux_fx_version) → 재시작**까지 모두 수행됩니다.  
즉, 로컬에서 이미지를 빌드·푸시한 뒤 Azure CLI로 `az functionapp config set --linux-fx-version "DOCKER|..."` 및 `az functionapp restart`까지 스크립트가 처리합니다.

```bash
./scripts/deploy-docker.sh
```

로컬에 Docker를 쓰지 않고 ACR에서만 빌드하려면:

```bash
./scripts/deploy-docker.sh --acr-build
```

- 사전에 `terraform apply`로 ACR·Function App이 있어야 합니다.
- `az login` 되어 있어야 합니다.

스크립트 상세는 [scripts/README.md](scripts/README.md)를 참고하세요.

## 6. 동작 확인

- **헬스**: `https://<function-app-name>.azurewebsites.net/api/health`
- **오케스트레이터**: `POST .../api/start-sample-orchestrator` (기존과 동일)

## 7. 에러/로그 확인

에러 원인을 확인할 때 아래 순서로 보면 좋습니다.

**1) 터미널에서 실시간 로그**

```bash
./scripts/show-logs.sh          # 실시간 로그 스트리밍 (Ctrl+C 종료)
./scripts/show-logs.sh deployment   # 최근 배포 로그만
./scripts/show-logs.sh urls    # 포털 URL만 출력
```

**2) Azure 포털**

- [Azure Portal](https://portal.azure.com) → 리소스 그룹 → **Function App** 선택
- **모니터링** → **로그 스트림**: 실시간 stdout/stderr
- **배포** → **배포 센터** / **로그**: 배포 실패 시 여기서 확인
- **개발 도구** → **고급 도구(Kudu)** → **Debug console** → `LogFiles` 폴더

**3) Application Insights**

- 같은 리소스 그룹의 **Application Insights** 리소스 → **로그** / **실패한 요청** / **트랜잭션 검색**  
  (예외 메시지, 스택 트레이스 확인 가능)

**4) 컨테이너가 안 뜨는 경우**

- **배포** → **배포 센터**: 이미지 풀 실패 시 ACR 로그인(Managed Identity) 확인
- **설정** → **구성** → **일반 설정**: `DOCKER_CUSTOM_IMAGE_NAME`, `DOCKER_REGISTRY_SERVER_URL` 값 확인

## 주의사항

- **Plan**: 컨테이너 배포는 **Consumption(Y1) 미지원**이므로 **Elastic Premium(EP1)** 사용. 비용이 달라집니다.
- **ACR 이름**: 전역 고유해야 하며, 이미 사용 중이면 `terraform.tfvars`의 `acr_name`을 다른 값으로 변경하세요.
- **이미지 업데이트**: 같은 태그(`latest`)로 다시 푸시한 뒤에는 위처럼 Function App만 재시작하면 됩니다.
