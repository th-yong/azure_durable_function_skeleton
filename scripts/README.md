# scripts

배포·로컬 실행·로그 확인용 스크립트입니다. 프로젝트 루트에서 실행하세요.

| 스크립트 | 용도 | 실행 예시 |
|----------|------|-----------|
| `deploy-docker.sh` | Azure 배포 (빌드 → ACR 푸시 → linux_fx_version 설정 → 재시작) | `./scripts/deploy-docker.sh` |
| `run-docker-local.sh` | 로컬 Docker 테스트 (terraform output으로 env 주입) | `./scripts/run-docker-local.sh` |
| `show-logs.sh` | Function App 로그 스트리밍 | `./scripts/show-logs.sh` |

## 상세

- **deploy-docker.sh**  
  `--acr-build` 옵션으로 ACR에서 빌드할 수 있음. 환경변수: `ACR_NAME`, `ACR_SERVER`, `FUNCTION_APP_NAME`, `RESOURCE_GROUP`, `DOCKER_IMAGE_NAME`, `DOCKER_IMAGE_TAG` 로 오버라이드 가능.

- **run-docker-local.sh**  
  `.env`가 있으면 사용하고, 없으면 terraform output으로 Storage/OpenAI/Search/App Insights 값을 채워서 컨테이너를 띄움. Azurite 없이 실제 Azure 리소스로 테스트 가능.

- **show-logs.sh**  
  `./scripts/show-logs.sh tail`(기본), `deployment`, `urls` 모드 지원. `urls`는 포털 로그/모니터링 링크만 출력.
