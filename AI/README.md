# AI RAG Service (`AI/`)

Local **Retrieval-Augmented Generation (RAG)** service for indexing PDF textbooks into **Qdrant** using **Ollama** embeddings (`bge-m3`) and generating grounded answers with **Llama 3.1** (`llama3.1:8b`) over a **FastAPI** REST API (`main.py`).

---

## Architecture & Pipeline

```text
PDF Dataset (<root>/<subject>/*.pdf)
  └─► pipeline_preprocess.py  (PyMuPDF + clean_text + word chunking)
        └─► Ollama /api/embeddings (bge-m3, 1024-d)
              └─► Qdrant (collection: tai_lieu_pdf, Cosine)
                    └─► main.py (FastAPI :8000)
                          ├─► POST /api/rag/search  (retrieval only)
                          └─► POST /api/rag/ask     (retrieval + Ollama /api/chat llama3.1:8b)
```

---

## Python Environment & Libraries

- **Python Version**: `3.12.7`
- **Core Dependencies** (`requirements.txt`):

| Package | Version | Role |
| --- | --- | --- |
| `qdrant-client` | `1.19.0` | Qdrant vector database client (`QdrantClient`, `PointStruct`, `Filter`, `VectorParams`) |
| `pymupdf` | `1.28.2` | PDF parsing and page-level text extraction (`import fitz`) |
| `requests` | `2.34.2` | HTTP requests to local Ollama `/api/embeddings` and `/api/chat` endpoints |
| `fastapi` | `0.141.1` | REST API framework serving `/health`, `/api/rag/search`, and `/api/rag/ask` |
| `uvicorn` | `0.52.4` | ASGI server running `main:app` on `0.0.0.0:8000` |
| `pydantic` | `2.13.5` | Request/response schema validation (`AskRequest`, `AskResponse`, `SearchRequest`, `SourceChunk`) |

> Key transitive runtime packages installed in the `.venv`: `httpx==0.28.1`, `grpcio==1.83.1`, `numpy==2.5.3`, `starlette==1.6.0`, `pydantic_core==2.46.5`, `protobuf==7.36.1`.

### Setup Virtual Environment

```powershell
cd AI
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

*(On macOS/Linux, activate with `source .venv/bin/activate`.)*

---

## Installing & Using Qdrant

Qdrant is used as the vector database on `localhost:6333`.

### 1. Install and Start Qdrant

#### Option A: Docker (Recommended)

```powershell
docker pull qdrant/qdrant
docker run -d --name qdrant `
  -p 6333:6333 `
  -p 6334:6334 `
  -v "${PWD}\qdrant_storage:/qdrant/storage" `
  qdrant/qdrant
```

*(On Linux/macOS, replace `${PWD}\qdrant_storage` with `$(pwd)/qdrant_storage`.)*

#### Option B: Local Binary (Without Docker)

1. Download the prebuilt archive for your OS from the [Qdrant GitHub Releases](https://github.com/qdrant/qdrant/releases).
2. Extract it and run the `qdrant` executable (`./qdrant` or `qdrant.exe`). By default, it listens on REST port `6333` and gRPC port `6334`.

### 2. Verify & Use Qdrant

- **Web Dashboard**: Open `http://localhost:6333/dashboard` in a browser to inspect collections, points, payloads, and run test queries visually.
- **Health / Collections Check**:
  ```powershell
  curl http://localhost:6333/collections
  ```
- **Collection Schema Used in This Project**:
  - **Collection name**: `tai_lieu_pdf`
  - **Vector size**: `1024` (matches `bge-m3` embedding output)
  - **Distance metric**: `Distance.COSINE`
  - **Point ID**: Deterministic UUIDv5 generated from `"{pdf_path}-{page}-{chunk_idx}"` (`make_stable_id`), preventing duplicates on re-runs and enabling resume.
  - **Payload fields**:
    - `noi_dung`: Cleaned text chunk
    - `trang`: 1-based PDF page number
    - `danh_muc`: Subject/category tag derived from the PDF's parent folder name
    - `nguon`: Full source PDF path
    - `chunk`: 0-based chunk index within the page

---

## Installing & Running Ollama

Both text embeddings and answer generation run locally through **Ollama** (`http://localhost:11434`):

1. Install Ollama from [ollama.com](https://ollama.com).
2. Pull the required models:
   ```powershell
   ollama pull bge-m3
   ollama pull llama3.1:8b
   ```
3. Ensure Ollama is running (`ollama serve` if not already running as a background service).

---

## Configuration Reference

All configurations are currently defined as constants at the top of each script:

| Setting | Default Value | Defined In | Purpose |
| --- | --- | --- | --- |
| Qdrant host / port | `localhost` / `6333` | `create_vector_database.py`, `pipeline_preprocess.py`, `test_retrieval.py` | Qdrant REST connection |
| `collection_name` / `COLLECTION_NAME` | `"tai_lieu_pdf"` | `create_vector_database.py`, `pipeline_preprocess.py`, `test_retrieval.py` | Target Qdrant collection |
| `EMBEDDING_DIM` | `1024` | `create_vector_database.py` | Vector dimension for `bge-m3` |
| `EMBEDDING_MODEL` | `"bge-m3"` | `pipeline_preprocess.py`, `test_retrieval.py` | Ollama embedding model (must match between indexing and querying) |
| `OLLAMA_URL` | `"http://localhost:11434/api/embeddings"` | `pipeline_preprocess.py`, `test_retrieval.py` | Ollama embeddings endpoint |
| `OLLAMA_CHAT_URL` | `"http://localhost:11434/api/chat"` | `test_RAG.py` | Ollama chat completion endpoint |
| `LLM_MODEL` | `"llama3.1:8b"` | `test_RAG.py` | Ollama LLM for grounded RAG responses |
| `CHUNK_SIZE` | `800` | `pipeline_preprocess.py` | Maximum characters per chunk (split on word boundaries) |
| `CHUNK_OVERLAP` | `150` | `pipeline_preprocess.py` | Approximate character overlap between consecutive chunks |
| `BATCH_SIZE` | `20` | `pipeline_preprocess.py` | Number of points buffered per Qdrant upsert |
| `OLLAMA_RETRIES` | `3` | `pipeline_preprocess.py` | Retry attempts per embedding request (`timeout=30s`) |
| `thu_muc_goc` | `r"C:\Users\LÊ ANH HUY\Desktop\dataset_pdf"` | `pipeline_preprocess.py` | Root folder containing subject subfolders of PDFs (**update before running**) |
| FastAPI server bind | `0.0.0.0:8000` (`reload=True`) | `main.py` | Exposes API on localhost and LAN |

### Expected PDF Dataset Structure

`pipeline_preprocess.py` walks `thu_muc_goc` recursively and uses each file's immediate parent folder name (`os.path.basename(root)`) as `danh_muc`:

```text
dataset_pdf/
├── triet hoc/
│   └── giao_trinh_triet_hoc.pdf
├── chu nghia xa hoi khoa hoc/
│   └── chu_nghia_xa_hoi_khoa_hoc.pdf
└── lap trinh c++/
    └── cpp_co_ban.pdf
```

---

## Step-by-Step Execution Order

Make sure **Qdrant** (`localhost:6333`) and **Ollama** (`localhost:11434`) are running before starting. Run the scripts inside `AI/` in the following order:

### Step 1: Initialize the Vector Collection (`create_vector_database.py`)

```powershell
python create_vector_database.py
```

- Connects to Qdrant and creates the `tai_lieu_pdf` collection (`size=1024`, `Distance.COSINE`) if it does not already exist.
- Safe to run multiple times (idempotent).

### Step 2: Preprocess & Index PDFs (`pipeline_preprocess.py`)

1. Open `pipeline_preprocess.py` and set `thu_muc_goc` (in `if __name__ == "__main__":`) to your local PDF dataset folder.
2. Run:
   ```powershell
   python pipeline_preprocess.py
   ```
- Extracts text page by page with PyMuPDF (`fitz`), removes common Studocu/Studeersnel watermark lines (`BOILERPLATE_PATTERNS`), splits into word-safe overlapping chunks, generates `bge-m3` embeddings via Ollama, and upserts batches of `20` points to Qdrant.
- `resume=True` is enabled by default: existing chunk IDs in Qdrant are skipped automatically if the script is re-run.

### Step 3: Test Vector Retrieval (`test_retrieval.py`)

```powershell
python test_retrieval.py
```

- Embeds the sample query (`cau_hoi_test`) with `bge-m3` and retrieves the top `5` matching chunks from Qdrant (`search_qdrant`), printing similarity scores (`Cosine`), subject (`danh_muc`), source file (`nguon`), page (`trang`), and excerpt (`noi_dung`).
- Supports optional subject filtering via `danh_muc`.

### Step 4: Test End-to-End RAG (`test_RAG.py`)

```powershell
python test_RAG.py
```

- Runs `rag_query`: calls `search_qdrant` for context chunks, builds a citation-aware prompt (`build_context`), and calls `llama3.1:8b` (`ask_llama`) instructed to answer strictly from the retrieved context.

### Step 5: Start the FastAPI Server (`main.py`)

```powershell
python main.py
```

*(Equivalent to `uvicorn main:app --host 0.0.0.0 --port 8000 --reload`.)*

- Server listens on `http://0.0.0.0:8000` (interactive Swagger UI at `http://localhost:8000/docs`).
- Available endpoints:
  - `GET /health` — Health check (`{"status": "ok"}`)
  - `POST /api/rag/search` — Retrieval only (`question`, `limit` `1–20`, optional `danh_muc`) -> returns `List[SourceChunk]`
  - `POST /api/rag/ask` — Full RAG (`question`, `limit` `1–20`, optional `danh_muc`) -> returns `{ "answer": ..., "sources": [...] }`
- To connect the Spring Boot backend (`backend/`), configure `RAG_BASE_URL` (or `app.rag.base-url` in `backend/src/main/resources/application.yml`) to point to this server (e.g., `http://localhost:8000` or your machine's LAN IP `http://<LAN-IP>:8000`).
