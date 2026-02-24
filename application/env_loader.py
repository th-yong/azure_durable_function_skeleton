from dotenv import load_dotenv
from utils.log_manager import logger


def load_env():
    """Load environment variables from .env file (and existing process env)."""
    load_dotenv()
    logger.info("환경변수를 로드했습니다.")
