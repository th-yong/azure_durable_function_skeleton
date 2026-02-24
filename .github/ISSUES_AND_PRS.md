# 기능별 이슈·PR 가이드

아래 순서대로 이슈를 만들고, 각 feature 브랜치를 푸시한 뒤 PR을 열어 `dev`에 머지하세요.

## 1. 이슈 생성 (한 번에)

```bash
# Terraform 인프라
gh issue create --title "chore(terraform): Azure 인프라 추가" \
  --body "Terraform: ACR, Function App, Storage, OpenAI, Search, App Insights, CORS"

# Docker 배포
gh issue create --title "feat(docker): Dockerfile 및 배포 스크립트" \
  --body "Dockerfile, deploy-docker.sh, run-docker-local.sh, show-logs.sh, DOCKER_DEPLOYMENT.md, DEPLOYMENT.md"

# 문서·env 정리
gh issue create --title "docs: README·.env.sample 정리 (Docker 전용, DURABLE_*)" \
  --body "README, .env.sample: Key Vault 제거, Docker만 안내, DURABLE_AZURE_* 형식"

# 앱: 헬스체크·env_loader
gh issue create --title "feat(app): 헬스체크 및 env_loader 정리" \
  --body "헬스체크(Storage/Blob/Search/OpenAI/AppInsights), env_loader 단순화, host.json extensionBundle"

# 기타 설정
gh issue create --title "chore: .funcignore, .gitignore, PROMPT_GUIDE, requirements" \
  --body ".funcignore, .gitignore(tfplan), PROMPT_GUIDE.md, requirements.txt"
```

## 2. 브랜치 푸시 및 PR 생성 (순서대로 머지)

```bash
# 1) Terraform
git checkout feature/terraform-infra && git push -u origin feature/terraform-infra
gh pr create --base dev --head feature/terraform-infra --title "chore(terraform): Azure 인프라 추가" --body "Closes #N"  # N = 위에서 만든 이슈 번호

# 2) Docker (dev 머지 후 진행)
git checkout dev && git pull origin dev
git checkout feature/docker-deploy && git rebase dev && git push -u origin feature/docker-deploy
gh pr create --base dev --head feature/docker-deploy --title "feat(docker): Dockerfile 및 배포 스크립트" --body "Closes #N"

# 3) Docs
git checkout dev && git pull origin dev
git checkout feature/docs-env && git rebase dev && git push -u origin feature/docs-env
gh pr create --base dev --head feature/docs-env --title "docs: README·.env.sample 정리" --body "Closes #N"

# 4) App
git checkout dev && git pull origin dev
git checkout feature/app-health && git rebase dev && git push -u origin feature/app-health
gh pr create --base dev --head feature/app-health --title "feat(app): 헬스체크 및 env_loader 정리" --body "Closes #N"

# 5) Chore
git checkout dev && git pull origin dev
git checkout feature/chore-files && git rebase dev && git push -u origin feature/chore-files
gh pr create --base dev --head feature/chore-files --title "chore: .funcignore, PROMPT_GUIDE, requirements" --body "Closes #N"
```

## 브랜치 요약

| 브랜치 | 커밋 내용 |
|--------|-----------|
| `feature/terraform-infra` | Terraform 인프라 (terraform/) |
| `feature/docker-deploy` | Dockerfile, scripts/, DEPLOYMENT.md, DOCKER_DEPLOYMENT.md |
| `feature/docs-env` | README.md, .env.sample |
| `feature/app-health` | function_app.py, application/, host.json, utils/log_manager.py, activities/orchestrators __init__ |
| `feature/chore-files` | .funcignore, .gitignore, PROMPT_GUIDE.md, requirements.txt |

**참고**: `dev`는 현재 `origin/dev`와 동일(5커밋 이전). 전체를 한 번에 반영하려면 `git checkout dev && git merge dev-backup-5commits` 후 푸시하면 됩니다.
