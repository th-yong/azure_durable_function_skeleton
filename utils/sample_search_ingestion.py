import os
from dataclasses import asdict
from typing import Any, Dict, Iterable, List, Optional

from azure.core.credentials import AzureKeyCredential
from azure.core.exceptions import HttpResponseError
from azure.search.documents import SearchClient
from azure.search.documents.indexes import SearchIndexClient
from azure.search.documents.indexes.models import (
    CorsOptions,
    HnswAlgorithmConfiguration,
    ScoringProfile,
    SearchField,
    SearchFieldDataType,
    SearchIndex,
    SearchableField,
    SemanticConfiguration,
    SemanticField,
    SemanticPrioritizedFields,
    SemanticSearch,
    SimpleField,
    TextWeights,
    VectorSearch,
    VectorSearchProfile,
)
from openai import AzureOpenAI

from utils.blob_manager import BlobStorageManager
from utils.exceptions import (
    EmbeddingGenerationError,
    IndexInitializationError,
    InvalidInputError,
    UploadToSearchError,
)
from utils.log_manager import logger
from utils.script_text_parser import ScriptDocument, parse_slide_documents


class SampleSearchIngestionService:
    VECTOR_DIMENSIONS = 3072

    def __init__(self) -> None:
        blob_conn = os.getenv("DURABLE_AZURE_BLOB_CONN_STR")
        container_name = os.getenv("DURABLE_AZURE_BLOB_CONT_NAME")
        search_endpoint = os.getenv("DURABLE_AZURE_SEARCH_ENDPOINT")
        search_key = os.getenv("DURABLE_AZURE_SEARCH_CREDENTIAL")
        openai_endpoint = os.getenv("DURABLE_AZURE_OPENAI_ENDPOINT")
        openai_key = os.getenv("DURABLE_AZURE_OPENAI_CREDENTIAL")
        openai_version = os.getenv("DURABLE_AZURE_OPENAI_API_VERSION")
        embedding_deployment = os.getenv("DURABLE_AZURE_OPENAI_EMBEDDING_DEPLOYMENT")

        missing = [
            name
            for name, value in [
                ("DURABLE_AZURE_BLOB_CONN_STR", blob_conn),
                ("DURABLE_AZURE_BLOB_CONT_NAME", container_name),
                ("DURABLE_AZURE_SEARCH_ENDPOINT", search_endpoint),
                ("DURABLE_AZURE_SEARCH_CREDENTIAL", search_key),
                ("DURABLE_AZURE_OPENAI_ENDPOINT", openai_endpoint),
                ("DURABLE_AZURE_OPENAI_CREDENTIAL", openai_key),
                ("DURABLE_AZURE_OPENAI_API_VERSION", openai_version),
                ("DURABLE_AZURE_OPENAI_EMBEDDING_DEPLOYMENT", embedding_deployment),
            ]
            if not value
        ]
        if missing:
            raise InvalidInputError(f"필수 환경변수가 없습니다: {', '.join(missing)}")

        self.blob_manager = BlobStorageManager(blob_conn, container_name)
        self.search_endpoint = search_endpoint
        self.search_credential = AzureKeyCredential(search_key)
        self.index_client = SearchIndexClient(self.search_endpoint, self.search_credential)
        self.openai_client = AzureOpenAI(
            azure_endpoint=openai_endpoint,
            api_key=openai_key,
            api_version=openai_version,
        )
        self.embedding_deployment = embedding_deployment

    def list_text_blobs(self, prefix: str) -> List[str]:
        return [blob_name for blob_name in self.blob_manager.list_blobs(prefix=prefix) if blob_name.lower().endswith(".txt")]

    def load_blob_documents(
        self,
        *,
        blob_prefix: str,
        max_files: Optional[int],
    ) -> Dict[str, Any]:
        blob_names = self.list_text_blobs(blob_prefix)
        selected_blobs = blob_names[:max_files] if max_files else blob_names
        return {
            "blob_prefix": blob_prefix,
            "listed_blob_count": len(blob_names),
            "selected_blobs": selected_blobs,
            "processed_file_count": len(selected_blobs),
        }

    def chunk_blob_documents(self, blob_names: List[str]) -> Dict[str, Any]:
        documents: List[Dict[str, Any]] = []
        failed_items: List[Dict[str, str]] = []

        for blob_name in blob_names:
            try:
                raw_text = self.blob_manager.download_blob(blob_name).decode("utf-8")
                documents.extend(asdict(document) for document in parse_slide_documents(blob_name, raw_text))
            except Exception as exc:
                logger.exception("텍스트 blob 처리 실패: %s", blob_name)
                failed_items.append({"blob_name": blob_name, "error": str(exc)})

        return {
            "documents": documents,
            "document_count": len(documents),
            "failed_items": failed_items,
        }

    def create_or_update_index(self, index_name: str) -> None:
        try:
            self.index_client.create_or_update_index(
                SearchIndex(
                    name=index_name,
                    fields=[
                        SimpleField(name="chunk_id", type=SearchFieldDataType.String, key=True, filterable=True, sortable=True),
                        SimpleField(name="blob_name", type=SearchFieldDataType.String, filterable=True),
                        SimpleField(name="source_file", type=SearchFieldDataType.String, filterable=True),
                        SimpleField(name="folder_name", type=SearchFieldDataType.String, filterable=True, facetable=True),
                        SimpleField(name="slide_number", type=SearchFieldDataType.Int32, filterable=True, sortable=True),
                        SearchableField(name="script_text", type=SearchFieldDataType.String, analyzer_name="ko.microsoft"),
                        SearchField(
                            name="script_text_vector",
                            type=SearchFieldDataType.Collection(SearchFieldDataType.Single),
                            searchable=True,
                            vector_search_dimensions=self.VECTOR_DIMENSIONS,
                            vector_search_profile_name="default-vector-profile",
                        ),
                        SearchField(
                            name="product_category",
                            type=SearchFieldDataType.Collection(SearchFieldDataType.String),
                            searchable=True,
                            filterable=True,
                            facetable=True,
                        ),
                        SimpleField(name="consultation_stage", type=SearchFieldDataType.String, filterable=True, facetable=True),
                        SimpleField(name="objection_type", type=SearchFieldDataType.String, filterable=True, facetable=True),
                        SimpleField(name="tone_style", type=SearchFieldDataType.String, filterable=True, facetable=True),
                        SearchField(
                            name="keywords",
                            type=SearchFieldDataType.Collection(SearchFieldDataType.String),
                            searchable=True,
                            filterable=True,
                            facetable=True,
                        ),
                        SimpleField(
                            name="compliance_flags",
                            type=SearchFieldDataType.Collection(SearchFieldDataType.String),
                            filterable=True,
                            facetable=True,
                        ),
                        SimpleField(name="mbti_type", type=SearchFieldDataType.String, filterable=True, facetable=True),
                    ],
                    vector_search=VectorSearch(
                        algorithms=[
                            HnswAlgorithmConfiguration(
                                name="default-algorithm",
                                parameters={"m": 4, "efConstruction": 400, "efSearch": 500, "metric": "cosine"},
                            )
                        ],
                        profiles=[
                            VectorSearchProfile(
                                name="default-vector-profile",
                                algorithm_configuration_name="default-algorithm",
                            )
                        ],
                    ),
                    semantic_search=SemanticSearch(
                        configurations=[
                            SemanticConfiguration(
                                name="default-semantic-config",
                                prioritized_fields=SemanticPrioritizedFields(
                                    title_field=SemanticField(field_name="source_file"),
                                    content_fields=[SemanticField(field_name="script_text")],
                                    keywords_fields=[SemanticField(field_name="keywords")],
                                ),
                            )
                        ]
                    ),
                    scoring_profiles=[
                        ScoringProfile(
                            name="relevance-boost",
                            text_weights=TextWeights(weights={"script_text": 2.0, "keywords": 1.5}),
                        )
                    ],
                    default_scoring_profile="relevance-boost",
                    cors_options=CorsOptions(allowed_origins=["*"], max_age_in_seconds=300),
                )
            )
        except Exception as exc:
            raise IndexInitializationError(
                f"인덱스 생성 또는 업데이트에 실패했습니다: {index_name}",
                cause=exc,
            ) from exc

    def generate_embeddings(self, texts: Iterable[str], batch_size: int = 16) -> List[List[float]]:
        all_texts = list(texts)
        embeddings: List[List[float]] = []
        for start in range(0, len(all_texts), batch_size):
            batch = all_texts[start:start + batch_size]
            try:
                response = self.openai_client.embeddings.create(
                    model=self.embedding_deployment,
                    input=batch,
                )
            except Exception as exc:
                raise EmbeddingGenerationError("임베딩 생성에 실패했습니다.", cause=exc) from exc
            embeddings.extend(item.embedding for item in sorted(response.data, key=lambda item: item.index))
        return embeddings

    def build_search_documents(self, documents: List[ScriptDocument]) -> List[Dict[str, Any]]:
        embeddings = self.generate_embeddings(document.script_text for document in documents)
        search_documents: List[Dict[str, Any]] = []
        for document, embedding in zip(documents, embeddings):
            payload = asdict(document)
            payload["script_text_vector"] = embedding
            search_documents.append(payload)
        return search_documents

    def embed_documents(self, documents: List[Dict[str, Any]]) -> Dict[str, Any]:
        typed_documents = [ScriptDocument(**document) for document in documents]
        search_documents = self.build_search_documents(typed_documents)
        return {
            "documents": search_documents,
            "document_count": len(search_documents),
        }

    def upload_documents(
        self,
        index_name: str,
        documents: List[Dict[str, Any]],
        overwrite_docs: bool,
        batch_size: int = 100,
    ) -> Dict[str, Any]:
        client = SearchClient(
            endpoint=self.search_endpoint,
            index_name=index_name,
            credential=self.search_credential,
        )
        uploaded_document_count = 0
        failed_items: List[Dict[str, str]] = []

        for start in range(0, len(documents), batch_size):
            batch = documents[start:start + batch_size]
            try:
                results = (
                    client.merge_or_upload_documents(batch)
                    if overwrite_docs
                    else client.upload_documents(batch)
                )
            except HttpResponseError as exc:
                raise UploadToSearchError("Search 업로드 배치가 실패했습니다.", cause=exc) from exc

            for result in results:
                if result.succeeded:
                    uploaded_document_count += 1
                else:
                    failed_items.append(
                        {
                            "chunk_id": result.key,
                            "error": result.error_message or "unknown error",
                        }
                    )

        return {
            "uploaded_document_count": uploaded_document_count,
            "failed_items": failed_items,
        }

    def upload_embedded_documents(
        self,
        *,
        index_name: str,
        documents: List[Dict[str, Any]],
        overwrite_docs: bool,
        create_or_update_index: bool,
        listed_blob_count: int,
        processed_file_count: int,
        failed_items: List[Dict[str, str]],
    ) -> Dict[str, Any]:
        if create_or_update_index:
            self.create_or_update_index(index_name)

        upload_summary = {"uploaded_document_count": 0, "failed_items": []}
        if documents:
            upload_summary = self.upload_documents(
                index_name=index_name,
                documents=documents,
                overwrite_docs=overwrite_docs,
            )

        return {
            "success": True,
            "index_name": index_name,
            "listed_blob_count": listed_blob_count,
            "processed_file_count": processed_file_count,
            "created_or_updated_index": create_or_update_index,
            "uploaded_document_count": upload_summary["uploaded_document_count"],
            "failed_items": failed_items + upload_summary["failed_items"],
        }
