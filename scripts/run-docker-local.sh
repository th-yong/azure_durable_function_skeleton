#!/usr/bin/env bash
# 로컬에서 Docker 이미지 빌드 후 실행해 Function App 동작 확인 (Azurite 불필요)
# 사용법: ./scripts/run-docker-local.sh
#   .env 있으면 그대로 사용. 없으면 terraform output으로 Azure Storage 연결 문자열을 가져와 사용.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TERRAFORM_DIR="$PROJECT_ROOT/terraform"
cd "$PROJECT_ROOT"

IMAGE_NAME="${DOCKER_IMAGE_NAME:-durable-functions-skeleton}"
IMAGE_TAG="${DOCKER_IMAGE_TAG:-local}"
CONTAINER_NAME="${CONTAINER_NAME:-durable-functions-skeleton-local}"
PORT="${PORT:-80}"

echo "=== 1. Docker 이미지 빌드 ==="
docker build --platform linux/amd64 -t "${IMAGE_NAME}:${IMAGE_TAG}" .

echo ""
echo "=== 2. 컨테이너 실행 (포트 ${PORT}) ==="

# .env에서 로드 (있으면)
if [ -f .env ]; then
  set -a
  # shellcheck source=/dev/null
  source .env
  set +a
  echo "  .env 로드함"
fi

# Storage: .env에 없으면 Terraform에서 가져오기 (Azurite 없이 실제 Azure Storage 사용)
CONN=$(cd "$TERRAFORM_DIR" && terraform output -raw storage_account_connection_string 2>/dev/null) || true
if [ -z "$AzureWebJobsStorage" ] || [ "$AzureWebJobsStorage" = "UseDevelopmentStorage=true"* ]; then
  if [ -n "$CONN" ]; then
    export AzureWebJobsStorage="$CONN"
    echo "  Storage: terraform output 사용 (Azurite 불필요)"
  else
    export AzureWebJobsStorage="${AzureWebJobsStorage:-UseDevelopmentStorage=true;DevelopmentStorageProxyUri=http://host.docker.internal:10000}"
    echo "  Storage: Terraform 출력 없음 → Azurite 기본값. (terraform apply 후 재실행하면 Azure Storage 사용)"
  fi
fi
if [ -z "${DURABLE_AZURE_BLOB_CONN_STR}" ] && [ -n "$CONN" ]; then
  export DURABLE_AZURE_BLOB_CONN_STR="$CONN"
  export DURABLE_AZURE_BLOB_CONT_NAME="${DURABLE_AZURE_BLOB_CONT_NAME:-documents}"
fi

# AI Search: .env에 없으면 Terraform에서 가져오기
if [ -z "${DURABLE_AZURE_SEARCH_ENDPOINT}" ]; then
  SEARCH_NAME=$(cd "$TERRAFORM_DIR" && terraform output -raw search_service_name 2>/dev/null) || true
  if [ -n "$SEARCH_NAME" ]; then
    export DURABLE_AZURE_SEARCH_ENDPOINT="https://${SEARCH_NAME}.search.windows.net"
    echo "  AI Search endpoint: terraform output 사용"
  fi
fi
if [ -z "${DURABLE_AZURE_SEARCH_CREDENTIAL}" ]; then
  SEARCH_KEY=$(cd "$TERRAFORM_DIR" && terraform output -raw search_admin_key 2>/dev/null) || true
  if [ -n "$SEARCH_KEY" ]; then
    export DURABLE_AZURE_SEARCH_CREDENTIAL="$SEARCH_KEY"
  fi
fi

# Azure OpenAI: .env에 없으면 Terraform에서 가져오기
if [ -z "${DURABLE_AZURE_OPENAI_ENDPOINT}" ]; then
  OAI_ENDPOINT=$(cd "$TERRAFORM_DIR" && terraform output -raw openai_endpoint 2>/dev/null) || true
  if [ -n "$OAI_ENDPOINT" ]; then
    export DURABLE_AZURE_OPENAI_ENDPOINT="$OAI_ENDPOINT"
    echo "  OpenAI endpoint: terraform output 사용"
  fi
fi
if [ -z "${DURABLE_AZURE_OPENAI_CREDENTIAL}" ]; then
  OAI_KEY=$(cd "$TERRAFORM_DIR" && terraform output -raw openai_primary_key 2>/dev/null) || true
  if [ -n "$OAI_KEY" ]; then
    export DURABLE_AZURE_OPENAI_CREDENTIAL="$OAI_KEY"
  fi
fi
if [ -z "${DURABLE_AZURE_OPENAI_API_VERSION}" ]; then
  OAI_VER=$(cd "$TERRAFORM_DIR" && terraform output -raw openai_api_version 2>/dev/null) || true
  if [ -n "$OAI_VER" ]; then
    export DURABLE_AZURE_OPENAI_API_VERSION="$OAI_VER"
  fi
fi
if [ -z "${DURABLE_AZURE_OPENAI_EMBEDDING_DEPLOYMENT}" ]; then
  OAI_EMB=$(cd "$TERRAFORM_DIR" && terraform output -raw openai_embedding_deployment_name 2>/dev/null) || true
  if [ -n "$OAI_EMB" ]; then
    export DURABLE_AZURE_OPENAI_EMBEDDING_DEPLOYMENT="$OAI_EMB"
  fi
fi
if [ -z "${DURABLE_AZURE_OPENAI_DEPLOYMENT}" ]; then
  OAI_CHAT=$(cd "$TERRAFORM_DIR" && terraform output -raw openai_chat_deployment_name 2>/dev/null) || true
  if [ -n "$OAI_CHAT" ]; then
    export DURABLE_AZURE_OPENAI_DEPLOYMENT="$OAI_CHAT"
  fi
fi

# Application Insights: .env에 없으면 Terraform에서 가져오기
if [ -z "${APPLICATIONINSIGHTS_CONNECTION_STRING}" ]; then
  APPINSIGHTS_CONN=$(cd "$TERRAFORM_DIR" && terraform output -raw application_insights_connection_string 2>/dev/null) || true
  if [ -n "$APPINSIGHTS_CONN" ]; then
    export APPLICATIONINSIGHTS_CONNECTION_STRING="$APPINSIGHTS_CONN"
    echo "  Application Insights: terraform output 사용"
  fi
fi

export FUNCTIONS_WORKER_RUNTIME="${FUNCTIONS_WORKER_RUNTIME:-python}"
export WEBSITE_HOSTNAME="${WEBSITE_HOSTNAME:-localhost:${PORT}}"

# 기존 같은 이름 컨테이너 제거
docker rm -f "$CONTAINER_NAME" 2>/dev/null || true

docker run -d --name "$CONTAINER_NAME" \
  -p "${PORT}:80" \
  -e AzureWebJobsStorage \
  -e FUNCTIONS_WORKER_RUNTIME \
  -e WEBSITE_HOSTNAME \
  -e "AzureFunctionsJobHost__Logging__Console__IsEnabled=true" \
  ${DURABLE_AZURE_BLOB_CONN_STR:+-e DURABLE_AZURE_BLOB_CONN_STR} \
  ${DURABLE_AZURE_BLOB_CONT_NAME:+-e DURABLE_AZURE_BLOB_CONT_NAME} \
  ${DURABLE_AZURE_SEARCH_ENDPOINT:+-e DURABLE_AZURE_SEARCH_ENDPOINT} \
  ${DURABLE_AZURE_SEARCH_CREDENTIAL:+-e DURABLE_AZURE_SEARCH_CREDENTIAL} \
  ${DURABLE_AZURE_OPENAI_ENDPOINT:+-e DURABLE_AZURE_OPENAI_ENDPOINT} \
  ${DURABLE_AZURE_OPENAI_CREDENTIAL:+-e DURABLE_AZURE_OPENAI_CREDENTIAL} \
  ${DURABLE_AZURE_OPENAI_API_VERSION:+-e DURABLE_AZURE_OPENAI_API_VERSION} \
  ${DURABLE_AZURE_OPENAI_EMBEDDING_DEPLOYMENT:+-e DURABLE_AZURE_OPENAI_EMBEDDING_DEPLOYMENT} \
  ${DURABLE_AZURE_OPENAI_DEPLOYMENT:+-e DURABLE_AZURE_OPENAI_DEPLOYMENT} \
  ${APPLICATIONINSIGHTS_CONNECTION_STRING:+-e APPLICATIONINSIGHTS_CONNECTION_STRING} \
  "${IMAGE_NAME}:${IMAGE_TAG}"

echo "  컨테이너 이름: $CONTAINER_NAME"
echo ""
echo "=== 3. 동작 확인 ==="
echo "  헬스:  curl -s http://localhost:${PORT}/api/health"
echo "  로그:  docker logs -f $CONTAINER_NAME"
echo "  중지:  docker stop $CONTAINER_NAME"
echo ""

# 잠깐 대기 후 헬스 한 번 호출
sleep 3
if curl -sf "http://localhost:${PORT}/api/health" >/dev/null 2>&1; then
  echo "  헬스체크 성공."
else
  echo "  헬스체크 실패 또는 아직 기동 중. 'docker logs -f $CONTAINER_NAME' 로 확인하세요."
fi
