#!/usr/bin/env bash
# Docker 이미지 빌드 → ACR 푸시 → Function App 재시작 (한 번에 실행)
# 사용법: 프로젝트 루트에서 ./scripts/deploy-docker.sh [--acr-build]
#   --acr-build : 로컬 docker 대신 az acr build 사용 (ACR에서 빌드)
# 환경변수로 오버라이드 가능: ACR_NAME, ACR_SERVER, FUNCTION_APP_NAME, RESOURCE_GROUP, DOCKER_IMAGE_NAME, DOCKER_IMAGE_TAG

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TERRAFORM_DIR="$PROJECT_ROOT/terraform"

cd "$PROJECT_ROOT"

USE_ACR_BUILD=false
for arg in "$@"; do
  case $arg in
    --acr-build) USE_ACR_BUILD=true ;;
    -h|--help)
      echo "Usage: $0 [--acr-build]"
      echo "  --acr-build  Use 'az acr build' (build on ACR) instead of local docker build + push"
      echo ""
      echo "Env overrides: ACR_NAME, ACR_SERVER, FUNCTION_APP_NAME, RESOURCE_GROUP, DOCKER_IMAGE_NAME, DOCKER_IMAGE_TAG"
      exit 0
      ;;
  esac
done

echo "=== 1/5 Terraform 출력 읽기 ==="
if ! [ -d "$TERRAFORM_DIR" ]; then
  echo "Error: terraform 디렉터리를 찾을 수 없습니다: $TERRAFORM_DIR"
  exit 1
fi

# 환경변수 미설정 시에만 terraform output 사용
if [ -z "$ACR_NAME" ] || [ -z "$ACR_SERVER" ]; then
  ACR_NAME=$(cd "$TERRAFORM_DIR" && terraform output -raw acr_name 2>/dev/null) || true
  ACR_SERVER=$(cd "$TERRAFORM_DIR" && terraform output -raw acr_login_server 2>/dev/null) || true
fi
if [ -z "$IMAGE_NAME" ] && [ -n "$ACR_SERVER" ]; then
  FULL_IMAGE=$(cd "$TERRAFORM_DIR" && terraform output -raw docker_image_full 2>/dev/null) || true
  if [ -n "$FULL_IMAGE" ]; then
    IMAGE_NAME="${FULL_IMAGE%:*}"
    IMAGE_TAG="${FULL_IMAGE##*:}"
  fi
fi
if [ -z "$IMAGE_NAME" ] && [ -n "$ACR_SERVER" ]; then
  IMAGE_NAME="${ACR_SERVER}/${DOCKER_IMAGE_NAME:-durable-functions-skeleton}"
fi
if [ -z "$IMAGE_TAG" ]; then
  IMAGE_TAG="${DOCKER_IMAGE_TAG:-latest}"
fi
if [ -z "$FUNCTION_APP_NAME" ] || [ -z "$RG" ]; then
  FUNCTION_APP_NAME=$(cd "$TERRAFORM_DIR" && terraform output -raw function_app_name 2>/dev/null) || true
  RG=$(cd "$TERRAFORM_DIR" && terraform output -raw resource_group_name 2>/dev/null) || true
fi
[ -z "$RG" ] && [ -n "$RESOURCE_GROUP" ] && RG="$RESOURCE_GROUP"

if [ -z "$ACR_NAME" ] || [ -z "$ACR_SERVER" ]; then
  echo "Error: ACR 정보를 읽지 못했습니다."
  echo "  - Docker 배포용 Terraform(ACR 포함) 적용 후: cd terraform && terraform apply"
  echo "  - 또는 환경변수로 지정: ACR_NAME=myacr ACR_SERVER=myacr.azurecr.io $0"
  echo "  자세한 내용: DOCKER_DEPLOYMENT.md"
  exit 1
fi
if [ -z "$FUNCTION_APP_NAME" ] || [ -z "$RG" ]; then
  echo "Error: Function App/Resource Group을 읽지 못했습니다."
  echo "  - terraform apply 후 다시 실행하거나, 환경변수로 지정: FUNCTION_APP_NAME=xxx RESOURCE_GROUP=xxx $0"
  exit 1
fi

echo "  ACR: $ACR_NAME ($ACR_SERVER)"
echo "  Image: $IMAGE_NAME:$IMAGE_TAG"
echo "  Function App: $FUNCTION_APP_NAME (RG: $RG)"

echo ""
echo "=== 2/5 requirements.txt 생성 (uv) ==="
if command -v uv &>/dev/null; then
  if uv export --no-dev --no-hashes -o requirements.txt 2>/dev/null; then
    echo "  uv export 완료"
  else
    echo "  uv export 실패, 기존 requirements.txt 사용"
  fi
else
  echo "  uv 없음, 기존 requirements.txt 사용"
fi
if ! [ -f requirements.txt ]; then
  echo "Error: requirements.txt가 없습니다. 프로젝트 루트에서 'uv export --no-dev --no-hashes -o requirements.txt' 실행 후 다시 시도하세요."
  exit 1
fi

REPO_NAME="${IMAGE_NAME#$ACR_SERVER}"
REPO_NAME="${REPO_NAME#/}"
[ -z "$REPO_NAME" ] && REPO_NAME="durable-functions-skeleton"

if [ "$USE_ACR_BUILD" = true ]; then
  echo ""
  echo "=== 3/5 ACR에서 빌드 (az acr build) ==="
  az acr build --registry "$ACR_NAME" --image "${REPO_NAME}:${IMAGE_TAG}" .
else
  echo ""
  echo "=== 3/5 Docker 이미지 빌드 (linux/amd64, Azure 호환) ==="
  docker build --platform linux/amd64 -t "durable-functions-skeleton:$IMAGE_TAG" .
  echo ""
  echo "=== 4/5 ACR 로그인 및 푸시 ==="
  az acr login --name "$ACR_NAME"
  docker tag "durable-functions-skeleton:$IMAGE_TAG" "$IMAGE_NAME:$IMAGE_TAG"
  docker push "$IMAGE_NAME:$IMAGE_TAG"
fi

echo ""
echo "=== $([ "$USE_ACR_BUILD" = true ] && echo "4" || echo "5")/5 컨테이너 설정 및 재시작 ==="
az functionapp config set \
  --name "$FUNCTION_APP_NAME" \
  --resource-group "$RG" \
  --linux-fx-version "DOCKER|${IMAGE_NAME}:${IMAGE_TAG}"

# Private ACR pull은 Function App의 Managed Identity 인증 사용
az resource update \
  --ids "/subscriptions/$(az account show --query id -o tsv)/resourceGroups/${RG}/providers/Microsoft.Web/sites/${FUNCTION_APP_NAME}/config/web" \
  --set properties.acrUseManagedIdentityCreds=true \
  >/dev/null

az functionapp restart --name "$FUNCTION_APP_NAME" --resource-group "$RG"
echo "  재시작 요청 완료"

echo ""
echo "Done. URL: https://${FUNCTION_APP_NAME}.azurewebsites.net"
echo "헬스체크: https://${FUNCTION_APP_NAME}.azurewebsites.net/api/health"
