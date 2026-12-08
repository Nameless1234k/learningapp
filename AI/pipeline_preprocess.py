import fitz  # Thư viện PyMuPDF để đọc file PDF
import requests
import uuid
import os
import re
from qdrant_client import QdrantClient
from qdrant_client.models import PointStruct

from create_vector_database import ensure_collection_exists

# Cấu hình
OLLAMA_URL = "http://localhost:11434/api/embeddings"
QDRANT_CLIENT = QdrantClient(host="localhost", port=6333)
COLLECTION_NAME = "tai_lieu_pdf"

EMBEDDING_MODEL = "bge-m3"  # đổi từ nomic-embed-text sang bge-m3, hỗ trợ tiếng Việt tốt hơn

CHUNK_SIZE = 800     # tăng so với 500 cũ, vì bge-m3 hỗ trợ context dài hơn (8192 token)
CHUNK_OVERLAP = 150  # tăng overlap tương ứng để giữ mạch ngữ cảnh tốt hơn
BATCH_SIZE = 20      # số điểm gom lại trước khi upsert 1 lần lên vector database
OLLAMA_RETRIES = 3


# Các mẫu văn bản "rác" thường gặp khi tải PDF từ Studocu/Studeersnel/123doc...
# Thêm mẫu mới vào đây nếu gặp watermark khác trong tài liệu khác.
BOILERPLATE_PATTERNS = [
    r"lOMoARcPSD\s*\|?\s*\d+",                    # mã tracking đầu mỗi trang, vd: lOMoARcPSD|18607405
    r"Scan to open on Stud\w*",                    # "Scan to open on Studeersnel" / "Studocu"
    r"Downloaded by .*?\(.*?@.*?\)",                # "Downloaded by Tên (email@...)"
]


def clean_text(text: str) -> str:
    """Xóa các dòng watermark/footer lặp lại do PDF tải từ Studocu, tránh làm
    nhiễu embedding vì cùng 1 cụm rác xuất hiện giống hệt nhau ở mọi trang."""
    for pattern in BOILERPLATE_PATTERNS:
        text = re.sub(pattern, "", text, flags=re.IGNORECASE)
    # Dọn lại khoảng trắng/dòng trống thừa sau khi xóa
    text = re.sub(r"\n{2,}", "\n", text)
    return text.strip()


def chunk_text(text, size=CHUNK_SIZE, overlap=CHUNK_OVERLAP):
    """Cắt văn bản dài thành các đoạn nhỏ có overlap, CẮT THEO TỪ chứ không theo
    ký tự thô, để không bao giờ xén đôi 1 từ (tránh ra các mảnh vỡ như 'ôn ngữ...')."""
    words = text.split()  # tách theo khoảng trắng -> danh sách các từ nguyên vẹn
    if not words:
        return []

    chunks = []
    start = 0
    while start < len(words):
        current_chunk_words = []
        current_len = 0
        idx = start

        # Gom từ cho tới khi gần đạt độ dài `size` ký tự (không cắt giữa từ)
        while idx < len(words) and current_len + len(words[idx]) + 1 <= size:
            current_chunk_words.append(words[idx])
            current_len += len(words[idx]) + 1
            idx += 1

        # Trường hợp 1 từ đơn lẻ đã dài hơn cả `size` (hiếm gặp) -> vẫn phải lấy nó
        if not current_chunk_words and idx < len(words):
            current_chunk_words.append(words[idx])
            idx += 1

        chunk = " ".join(current_chunk_words).strip()
        if chunk:
            chunks.append(chunk)

        if idx >= len(words):
            break

        # Lùi lại một số từ để tạo overlap, tính theo xấp xỉ số ký tự overlap
        overlap_words = max(1, overlap // 6)  # ước lượng ~6 ký tự/từ tiếng Việt có dấu
        start = max(idx - overlap_words, start + 1)  # đảm bảo luôn tiến lên, tránh lặp vô hạn

    return chunks


def get_embedding_from_ollama(text, retries=OLLAMA_RETRIES):
    """Gọi Ollama để biến văn bản thành vector, có retry nếu lỗi tạm thời."""
    for attempt in range(1, retries + 1):
        try:
            response = requests.post(
                OLLAMA_URL,
                json={"model": EMBEDDING_MODEL, "prompt": text},
                timeout=30,
            )
            response.raise_for_status()
            return response.json()["embedding"]
        except Exception as e:
            print(f"  Lỗi gọi Ollama (lần {attempt}/{retries}): {e}")
    print("  Bỏ qua đoạn này sau nhiều lần thử thất bại.")
    return None


def make_stable_id(source: str, page: int, chunk_idx: int) -> str:
    """Sinh ID xác định (không ngẫu nhiên) từ nguồn + trang + vị trí chunk.
    Nhờ vậy, chạy lại cùng file PDF sẽ ghi đè (update) thay vì tạo bản ghi trùng."""
    raw = f"{source}-{page}-{chunk_idx}"
    return str(uuid.uuid5(uuid.NAMESPACE_DNS, raw))


def point_already_exists(point_id: str) -> bool:
    """Kiểm tra xem 1 ID đã có trong Qdrant chưa, để bỏ qua nếu đã xử lý
    ở lần chạy trước (giúp resume mà không phải gọi lại Ollama)."""
    result = QDRANT_CLIENT.retrieve(collection_name=COLLECTION_NAME, ids=[point_id])
    return len(result) > 0


def process_and_upload_pdf(pdf_path, danh_muc="Khác", batch_size=BATCH_SIZE, resume=True):
    """Đọc PDF, cắt đoạn, tạo vector và đẩy lên Qdrant theo từng batch.
    Nếu resume=True, các chunk đã tồn tại trong Qdrant từ lần chạy trước
    sẽ được bỏ qua, không tốn thời gian gọi lại Ollama."""
    ensure_collection_exists(QDRANT_CLIENT, COLLECTION_NAME)

    doc = fitz.open(pdf_path)
    batch = []
    total_chunks = 0
    skipped_chunks = 0

    for page_num in range(len(doc)):
        page = doc.load_page(page_num)
        raw_text = page.get_text().strip()  # hàm chỉ lấy text
        text = clean_text(raw_text)  # xóa watermark/footer trước khi chunk

        if not text:  # Bỏ qua trang trắng (hoặc trang chỉ toàn rác sau khi lọc)
            continue

        chunks = chunk_text(text)

        for chunk_idx, chunk in enumerate(chunks):
            point_id = make_stable_id(pdf_path, page_num + 1, chunk_idx)

            if resume and point_already_exists(point_id):
                skipped_chunks += 1
                continue  # đã xử lý ở lần chạy trước, không cần làm lại

            vector = get_embedding_from_ollama(chunk)
            if vector is None:
                continue  # đoạn lỗi thì bỏ qua, không làm sập cả pipeline

            point = PointStruct(
                id=point_id,
                vector=vector,
                payload={
                    "noi_dung": chunk,
                    "trang": page_num + 1,
                    "danh_muc": danh_muc,  # Đã gán danh mục môn học vào đây
                    "nguon": pdf_path,
                    "chunk": chunk_idx,
                },
            )
            batch.append(point)
            total_chunks += 1

        print(f"Đã xử lý xong trang {page_num + 1} ({len(chunks)} đoạn, "
              f"bỏ qua {skipped_chunks} đoạn đã có)")

        if len(batch) >= batch_size:
            QDRANT_CLIENT.upsert(collection_name=COLLECTION_NAME, points=batch)
            print(f"  -> Đã upsert {len(batch)} điểm vào Qdrant")
            batch = []

    if batch:
        QDRANT_CLIENT.upsert(collection_name=COLLECTION_NAME, points=batch)
        print(f"  -> Đã upsert {len(batch)} điểm còn lại vào Qdrant")

    print(f"Hoàn tất đẩy file PDF vào hệ thống vector! "
          f"Tổng cộng {total_chunks} đoạn mới, bỏ qua {skipped_chunks} đoạn đã có sẵn.\n")


if __name__ == "__main__":
    # Thay đường dẫn này thành thư mục MẸ chứa các thư mục con (lập trình c++, python...)
    thu_muc_goc = r"C:\Users\LÊ ANH HUY\Desktop\dataset_pdf"

    print(f"Bắt đầu quét thư mục gốc: {thu_muc_goc}\n")

    # os.walk quét sâu vào tất cả các thư mục con
    for root, dirs, files in os.walk(thu_muc_goc):
        for file in files:
            if file.lower().endswith(".pdf"):
                duong_dan_file = os.path.join(root, file)

                # Lấy tên thư mục chứa file làm tag môn học (VD: "lập trình c++")
                ten_thu_muc_mon_hoc = os.path.basename(root)

                print(f"=== Đang tải lên: {file} | Môn: {ten_thu_muc_mon_hoc} ===")
                try:
                    # Truyền ten_thu_muc_mon_hoc vào tham số danh_muc
                    process_and_upload_pdf(duong_dan_file, danh_muc=ten_thu_muc_mon_hoc)
                except Exception as e:
                    print(f"  [LỖI] Bỏ qua file {file} vì: {e}")

    print("\nHOÀN TẤT ĐẨY TOÀN BỘ DỮ LIỆU LÊN QDRANT!")