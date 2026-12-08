import requests
from qdrant_client import QdrantClient

# Cấu hình kết nối
OLLAMA_URL = "http://localhost:11434/api/embeddings"
QDRANT_CLIENT = QdrantClient(host="localhost", port=6333)
COLLECTION_NAME = "tai_lieu_pdf"

EMBEDDING_MODEL = "bge-m3"  # phải khớp với model đã dùng lúc embedding trong pipeline_preprocess.py


def embed_query(query_text: str):
    """Gọi Ollama biến câu hỏi thành vector 1024 chiều (bge-m3)."""
    response = requests.post(
        OLLAMA_URL,
        json={"model": EMBEDDING_MODEL, "prompt": query_text},
        timeout=30,
    )
    response.raise_for_status()
    return response.json()["embedding"]


def search_qdrant(query_text: str, limit: int = 5, danh_muc: str = None):
    """Tìm các đoạn văn bản liên quan nhất tới câu hỏi.
    Trả về list các hit (mỗi hit có .score và .payload) để tầng 2 dùng lại được."""
    query_vector = embed_query(query_text)

    # Lọc theo danh_muc nếu có truyền vào (ví dụ chỉ tìm trong môn "triết học")
    query_filter = None
    if danh_muc:
        from qdrant_client.models import Filter, FieldCondition, MatchValue
        query_filter = Filter(# lọc
            must=[FieldCondition(key="danh_muc", match=MatchValue(value=danh_muc))]
        )

    result = QDRANT_CLIENT.query_points(
        collection_name=COLLECTION_NAME,
        query=query_vector,
        limit=limit,
        query_filter=query_filter,
    )
    return result.points


def print_search_result(query_text: str, hits):
    print(f"Câu hỏi: '{query_text}'\n" + "=" * 60)
    if not hits:
        print("Không tìm thấy đoạn nào liên quan.")
        return
    for i, hit in enumerate(hits, 1):
        # hit.score thể hiện độ khớp, càng gần 1.0 càng chính xác (Cosine)
        print(f"\nKết quả {i} (Độ khớp: {hit.score:.4f}):")
        print(f"Môn học: {hit.payload.get('danh_muc')}")
        print(f"File nguồn: {hit.payload.get('nguon')} | Trang: {hit.payload.get('trang')}")
        print(f"Trích đoạn: {hit.payload.get('noi_dung')}")
        print("-" * 60)


if __name__ == "__main__":
    # Thay đổi câu hỏi này cho sát với kiến thức trong file PDF của bạn
    cau_hoi_test = "Đối tượng nghiên cứu của chủ nghĩa xã hội khoa học là gì?"
    hits = search_qdrant(cau_hoi_test, limit=5)
    print_search_result(cau_hoi_test, hits)