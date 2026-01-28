import datetime
from typing import List, Union, Optional, IO, Generator
from azure.core.exceptions import ResourceExistsError
from azure.storage.blob import (
    BlobServiceClient,
    ContainerClient,
    BlobClient,
    ContentSettings,
)
from azure.core.exceptions import ResourceNotFoundError
import unicodedata
import re
import os
import tempfile
import logging

from utils.exceptions import IndexerProcessError



def is_korean(text: str) -> bool:
    """문자열에 한글이 포함되어 있는지 확인"""
    return bool(re.search("[\uac00-\ud7a3]", text))


class BlobStorageManager:
    """
    Azure Blob Storage를 손쉽게 다룰 수 있도록
    컨테이너 및 블롭 단위 작업을 래핑한 유틸리티 클래스입니다.
    """

    def __init__(self, conn_str: str, container_name: str):
        """
        :param conn_str: Azure Storage 연결 문자열
        :param container_name: 작업할 컨테이너 이름
        """
        self.service_client: BlobServiceClient = (
            BlobServiceClient.from_connection_string(
                conn_str,
                connection_timeout=300,  # 연결 설정 타임아웃 (초)
                read_timeout=300,  # 데이터 전송 타임아웃 (초)
            )
        )
        self.container_client: ContainerClient = (
            self.service_client.get_container_client(container_name)
        )

    def create_container(self) -> None:
        """컨테이너를 생성합니다. 이미 존재하면 예외를 무시합니다."""
        try:
            self.service_client.create_container(self.container_client.container_name)
        except IndexerProcessError:
            logging.error("create container failed")
            raise


    def list_containers(self) -> List[str]:
        """스토리지 계정 내 모든 컨테이너 이름을 반환합니다."""
        return [c.name for c in self.service_client.list_containers()]

    def list_blobs(self, prefix: Optional[str] = None) -> List[str]:
        """
        컨테이너 내 블롭 이름 목록을 반환합니다.
        :param prefix: (선택) 해당 접두사로 시작하는 블롭만 필터링
        """

        ## 경로가 한글일 경우 normalize 해야 먹힘
        # if prefix and is_korean(prefix):
        #     prefix = unicodedata.normalize("NFD", prefix)

        return [
            b.name for b in self.container_client.list_blobs(name_starts_with=prefix)
        ]

    def upload_blob(
        self, blob_name: str, data: Union[bytes, str, IO], overwrite: bool = False
    ) -> None:
        """
        블롭을 업로드합니다.
        :param blob_name: 컨테이너 내에 저장할 블롭 경로
        :param data: bytes, str, 또는 파일 객체
        :param overwrite: 기존 블롭 덮어쓰기 여부
        """
        blob_client: BlobClient = self.container_client.get_blob_client(blob_name)
        blob_client.upload_blob(
            data, overwrite=overwrite, max_concurrency=1, timeout=600
        )

    def download_blob(self, blob_name: str) -> bytes:
        """
        블롭을 다운로드하여 바이트로 반환합니다.
        :param blob_name: 다운로드할 블롭 경로
        """
        blob_client: BlobClient = self.container_client.get_blob_client(blob_name)
        return blob_client.download_blob(timeout=600).readall()

    def download_blob_to_file(self, blob_name: str, file_path: str) -> None:
        """
        블롭을 로컬 파일로 저장합니다.
        :param blob_name: 다운로드할 블롭 경로
        :param file_path: 저장할 로컬 파일 경로
        """
        blob_client: BlobClient = self.container_client.get_blob_client(blob_name)
        stream = blob_client.download_blob(timeout=600)
        with open(file_path, "wb") as f:
            f.write(stream.readall())

    def upload_text(
        self,
        blob_name: str,
        text: str,
        content_type: str = "text/plain; charset=utf-8",
        overwrite: bool = True,
    ) -> None:
        """
        타사 약관 text hidden mark 추가시 io bound 때문에 blob uplaod 로직
        :param blob_name: 저장할 blob name
        :param text: 저장할 타사약관 text
        :param content_type: 저장할 content type
        :param overwrite: 덮어쓰기 할건지 여부

        """
        blob_client = self.container_client.get_blob_client(blob_name)
        blob_client.upload_blob(
            # text.encode("utf-8", errors="replace"), # \udfb3 이런 문자 깨짐 방지 (utf-8로 인코딩 불가 문자 ?로 대체)
            text.encode("utf-8"),
            overwrite=overwrite,
            content_settings=ContentSettings(content_type=content_type),
            max_concurrency=1,
            timeout=600,
        )

    def blob_exists(self, blob_name: str) -> bool:
        blob_client = self.container_client.get_blob_client(blob_name)
        return blob_client.exists()
