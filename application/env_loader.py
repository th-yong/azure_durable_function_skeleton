import os
from dotenv import load_dotenv
from azure.identity import DefaultAzureCredential
from azure.keyvault.secrets import SecretClient
from utils.log_manager import logger
from utils.exceptions import IndexerProcessError, log_exception


def load_env_with_keyvault(secret_keys: list):
    """
    Loads environment variables and retrieves secrets from Azure Key Vault.

    Parameters:
        secret_keys (list): A list of secret names to fetch from Key Vault.

    Returns:
        None: Exits early if KEYVAULT_URL is not set, Key Vault client initialization fails, or secret retrieval fails.
    """
    # 1. .env 파일 로드
    load_dotenv()

    kv_url = os.getenv("KEYVAULT_URL")
    if not kv_url:
        logger.error(
            "Environment variable KEYVAULT_URL이 설정되지 않았습니다. Key Vault에서 환경변수를 가져오지 않습니다."
        )
        return

    # 2. Key Vault 클라이언트 준비
    try:
        credential = DefaultAzureCredential()
        secret_client = SecretClient(vault_url=kv_url, credential=credential)
    except IndexerProcessError:
        logger.error(f"Key Vault 클라이언트 초기화에 실패했습니다: {log_exception()}")
        return

    # 3. 각 환경변수 체크 및 Key Vault에서 보충
    for key in secret_keys:
        if not os.getenv(key):
            try:
                secret = secret_client.get_secret(key)
                os.environ[key] = secret.value
                val = secret.value
                if len(val) > 8:
                    masked = val[:4] + "***" + val[-4:]
                else:
                    masked = "***"
                logger.info(f"KeyVault에서 {key}를 불러왔습니다: {masked}")
            except IndexerProcessError:
                logger.warning(
                    f"KeyVault에서 {key}를 불러오지 못했습니다: {log_exception()}"
                )