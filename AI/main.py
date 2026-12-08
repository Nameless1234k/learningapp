from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field
from typing import Optional, List

from test_retrieval import search_qdrant
from test_RAG import build_context, ask_llama

app = FastAPI(title="RAG Local API", version="1.0")


# ===== Định nghĩa dữ liệu vào/ra (Pydantic models) =====

class AskRequest(BaseModel):
    question: str = Field(..., min_length=1, description="Câu hỏi của người dùng")
    limit: int = Field(5, ge=1, le=20, description="Số đoạn context lấy ra tối đa")
    danh_muc: Optional[str] = Field(None, description="Lọc theo môn học/chủ đề, vd: 'triết học'")


class SourceChunk(BaseModel):
    noi_dung: str
    nguon: str
    trang: int
    danh_muc: Optional[str] = None
    score: float


class AskResponse(BaseModel):
    answer: str
    sources: List[SourceChunk]


class SearchRequest(BaseModel):
    question: str = Field(..., min_length=1)
    limit: int = Field(5, ge=1, le=20)
    danh_muc: Optional[str] = None


# ===== Endpoints =====

@app.get("/health")
def health_check():
    """Kiểm tra server có sống không, dùng để backend Kotlin ping thử trước khi gọi thật."""
    return {"status": "ok"}


@app.post("/api/rag/search", response_model=List[SourceChunk])
def search_only(req: SearchRequest):
    """Tầng 1: chỉ tìm kiếm, không gọi LLM. Dùng để debug hoặc khi backend chỉ cần
    trích đoạn tài liệu liên quan, tự xử lý câu trả lời theo cách riêng."""
    try:
        hits = search_qdrant(req.question, limit=req.limit, danh_muc=req.danh_muc)
    except Exception as e:
        raise HTTPException(status_code=502, detail=f"Lỗi khi tìm kiếm: {e}")

    return [
        SourceChunk(
            noi_dung=h.payload.get("noi_dung", ""),
            nguon=h.payload.get("nguon", ""),
            trang=h.payload.get("trang", 0),
            danh_muc=h.payload.get("danh_muc"),
            score=h.score,
        )
        for h in hits
    ]


@app.post("/api/rag/ask", response_model=AskResponse)
def ask(req: AskRequest):
    """Tầng 2: full RAG - tìm context rồi gọi Llama 3.1 sinh câu trả lời.
    Đây là endpoint chính mà backend Kotlin sẽ gọi."""
    try:
        hits = search_qdrant(req.question, limit=req.limit, danh_muc=req.danh_muc)
    except Exception as e:
        raise HTTPException(status_code=502, detail=f"Lỗi khi tìm kiếm trong Qdrant: {e}")

    if not hits:
        return AskResponse(
            answer="Không tìm thấy tài liệu liên quan trong database để trả lời câu hỏi này.",
            sources=[],
        )

    context = build_context(hits)
    try:
        answer = ask_llama(req.question, context)
    except Exception as e:
        raise HTTPException(status_code=502, detail=f"Lỗi khi gọi Llama qua Ollama: {e}")

    sources = [
        SourceChunk(
            noi_dung=h.payload.get("noi_dung", ""),
            nguon=h.payload.get("nguon", ""),
            trang=h.payload.get("trang", 0),
            danh_muc=h.payload.get("danh_muc"),
            score=h.score,
        )
        for h in hits
    ]
    return AskResponse(answer=answer, sources=sources)


if __name__ == "__main__":
    import uvicorn
    # host="0.0.0.0" cho phép máy khác trong cùng mạng Wi-Fi gọi qua IP LAN của máy này
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)