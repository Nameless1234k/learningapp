from qdrant_client import QdrantClient
from qdrant_client.models import Distance, VectorParams

# 1. Kết nối tới Qdrant
client = QdrantClient(host="localhost", port=6333)
collection_name = "tai_lieu_pdf"

EMBEDDING_DIM = 1024  # bge-m3 có chiều vector là 1024


def ensure_collection_exists(qdrant_client: QdrantClient, name: str, dim: int = EMBEDDING_DIM):
    """Tạo collection nếu chưa tồn tại. Hàm này idempotent:
    gọi 1 lần hay nhiều lần cũng không gây lỗi hay tạo trùng collection."""
    if not qdrant_client.collection_exists(collection_name=name):
        qdrant_client.create_collection(
            collection_name=name,
            vectors_config=VectorParams(size=dim, distance=Distance.COSINE),
        )
        print(f"Đã tạo collection: {name}")
    else:
        print(f"Collection {name} đã tồn tại.")


if __name__ == "__main__":
    # Chạy trực tiếp file này để setup collection lần đầu
    ensure_collection_exists(client, collection_name)