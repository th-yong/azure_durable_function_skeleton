# Azure Functions Python 3.12 공식 베이스 (월별 업데이트 권장)
# ACR 빌드는 amd64에서 실행됨. 로컬(Apple Silicon) 빌드 시 deploy-docker.sh에서 --platform linux/amd64 사용
FROM mcr.microsoft.com/azure-functions/python:4-python3.12

COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /usr/local/bin/

ENV AzureWebJobsScriptRoot=/home/site/wwwroot \
    AzureFunctionsJobHost__Logging__Console__IsEnabled=true \
    PYTHON_ISOLATE_WORKER_DEPENDENCIES=1 \
    FUNCTIONS_WORKER_RUNTIME=python

COPY . /home/site/wwwroot
WORKDIR /home/site/wwwroot

RUN uv sync --frozen
ENV PATH="/home/site/wwwroot/.venv/bin:$PATH"
