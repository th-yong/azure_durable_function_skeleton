#!/usr/bin/env bash
# Function App 로그 확인 (실시간 스트리밍 또는 최근 배포 로그)
# 사용법: ./scripts/show-logs.sh [tail|deployment|urls]
#   tail        - 실시간 로그 스트리밍 (기본)
#   deployment  - 최근 배포 로그만 출력
#   urls        - 포털 로그/모니터링 URL만 출력

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TERRAFORM_DIR="$PROJECT_ROOT/terraform"

MODE="${1:-tail}"

cd "$PROJECT_ROOT"

FUNCTION_APP_NAME=$(cd "$TERRAFORM_DIR" && terraform output -raw function_app_name 2>/dev/null) || true
RG=$(cd "$TERRAFORM_DIR" && terraform output -raw resource_group_name 2>/dev/null) || true
[ -n "$RESOURCE_GROUP" ] && RG="$RESOURCE_GROUP"
[ -n "$FUNCTION_APP_NAME_OVERRIDE" ] && FUNCTION_APP_NAME="$FUNCTION_APP_NAME_OVERRIDE"

if [ -z "$FUNCTION_APP_NAME" ] || [ -z "$RG" ]; then
  echo "Error: Function App 이름 또는 리소스 그룹을 찾을 수 없습니다."
  echo "  cd terraform && terraform output"
  echo "  또는 RESOURCE_GROUP=xxx FUNCTION_APP_NAME_OVERRIDE=xxx $0"
  exit 1
fi

echo "Function App: $FUNCTION_APP_NAME"
echo "Resource Group: $RG"
echo ""

case "$MODE" in
  urls)
    echo "=== 포털에서 로그 확인 ==="
    echo "  로그 스트리밍: https://portal.azure.com/#resource/subscriptions/.../resourceGroups/$RG/providers/Microsoft.Web/sites/$FUNCTION_APP_NAME/logStream"
    echo "  모니터링:     https://portal.azure.com/#resource/subscriptions/.../resourceGroups/$RG/providers/Microsoft.Web/sites/$FUNCTION_APP_NAME/monitor"
    echo "  간단 URL:     https://portal.azure.com → 리소스에서 '$FUNCTION_APP_NAME' 검색 → 모니터링 / 로그 스트림"
    echo ""
    echo "  Application Insights(에러/트레이스): 포털에서 App Insights 리소스 → 로그 / 실패한 요청"
    exit 0
    ;;
  deployment)
    echo "=== 최근 배포 로그 ==="
    az functionapp log deployment show --name "$FUNCTION_APP_NAME" --resource-group "$RG" 2>/dev/null || {
      echo "배포 로그 없거나 az CLI 실패. 'tail' 모드 또는 포털 로그 스트림을 사용하세요."
      exit 1
    }
    exit 0
    ;;
  tail|*)
    echo "=== 실시간 로그 스트리밍 (종료: Ctrl+C) ==="
    az webapp log tail --name "$FUNCTION_APP_NAME" --resource-group "$RG"
    ;;
esac
