# 배포 가이드

이 프로젝트는 **Docker 배포만** 지원합니다. zip(코드) 배포는 사용하지 않습니다.

## 배포 절차

1. **인프라**: Terraform으로 ACR·Function App·Storage·OpenAI 등 생성  
   → [terraform/README.md](terraform/README.md) 참고  
2. **배포**: Docker 이미지 빌드 → ACR 푸시 → Function App 컨테이너 설정·재시작  
   → **[DOCKER_DEPLOYMENT.md](DOCKER_DEPLOYMENT.md)** 참고

## 빠른 실행

```bash
# 의존성
uv sync

# 로컬 Docker 테스트
./scripts/run-docker-local.sh

# Azure 배포
./scripts/deploy-docker.sh

# 로그 확인
./scripts/show-logs.sh
```

상세 단계·옵션·문제 해결은 [DOCKER_DEPLOYMENT.md](DOCKER_DEPLOYMENT.md)를 참고하세요.
