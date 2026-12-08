import requests

from test_retrieval import search_qdrant

OLLAMA_CHAT_URL = "http://localhost:11434/api/chat"
LLM_MODEL = "llama3.1:8b"


def build_context(hits) -> str:
    """Ghép các đoạn tìm được thành 1 khối context, kèm nguồn để LLM có thể trích dẫn."""
    parts = []
    for i, hit in enumerate(hits, 1):
        noi_dung = hit.payload.get("noi_dung", "")
        nguon = hit.payload.get("nguon", "")
        trang = hit.payload.get("trang", "")
        parts.append(f"[Đoạn {i} - nguồn: {nguon}, trang {trang}]\n{noi_dung}")
    return "\n\n".join(parts)


def ask_llama(question: str, context: str) -> str:
    """Gọi Llama 3.1 qua Ollama, chỉ cho phép trả lời dựa trên context truy xuất được."""
    system_prompt = (
        "Bạn là trợ lý học tập. Chỉ được trả lời dựa trên các đoạn tài liệu được cung cấp "
        "trong phần CONTEXT dưới đây. Nếu không tìm thấy thông tin liên quan trong context, "
        "hãy nói rõ là không có đủ thông tin, không được tự bịa ra câu trả lời."
    )
    user_prompt = f"CONTEXT:\n{context}\n\nCÂU HỎI: {question}"

    response = requests.post(
        OLLAMA_CHAT_URL,
        json={
            "model": LLM_MODEL,
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ],
            "stream": False,
        },
        timeout=120,
    )
    response.raise_for_status()
    return response.json()["message"]["content"]


def rag_query(question: str, limit: int = 5, danh_muc: str = None) -> str:
    """Pipeline đầy đủ: câu hỏi -> tìm context trong Qdrant -> Llama 3.1 trả lời."""
    hits = search_qdrant(question, limit=limit, danh_muc=danh_muc)

    if not hits:
        return "Không tìm thấy tài liệu liên quan trong database để trả lời câu hỏi này."

    context = build_context(hits)
    answer = ask_llama(question, context)
    return answer


if __name__ == "__main__":
    cau_hoi = "Đối tượng nghiên cứu của chủ nghĩa xã hội khoa học là gì?"

    print(f"Câu hỏi: {cau_hoi}\n" + "=" * 60)
    tra_loi = rag_query(cau_hoi, limit=5)
    print(f"\nTrả lời:\n{tra_loi}")