# Learning App

A full-stack political theory learning, quiz practice, and AI-assisted textbook lookup platform consisting of a **Spring Boot (Kotlin)** REST API backend, a **Flutter** cross-platform student app and Web Admin portal, and an external **RAG AI Server** integration (FastAPI + Qdrant + Ollama).

---

## System Architecture

```mermaid
flowchart LR
    Student["Student App<br/>(Flutter Mobile / Web)"] -->|REST + JWT| Backend["Backend API<br/>(Spring Boot / Kotlin :8080)"]
    Admin["Web Admin Portal<br/>(Flutter Web :4000)"] -->|REST + Multipart| Backend
    Backend -->|JPA / JDBC| DB[("PostgreSQL<br/>(database: app)")]
    Backend -->|File I/O| Storage[("PDF Storage<br/>backend/uploads/documents/")]
    Backend -->|"/health, /api/rag/ask"| RAG["External RAG AI Server<br/>(FastAPI + Qdrant + Ollama)"]
```

---

## Tech Stack

- **Backend (`backend/`)**:
  - Kotlin `2.1.10`, Java `21`, Spring Boot `3.3.5` (`spring-boot-starter-web`, `data-jpa`, `validation`, `mail`, `security`)
  - Authentication & Security: `BCryptPasswordEncoder`, JWT (`io.jsonwebtoken:jjwt-*` `0.12.6`)
  - Document Processing: Apache PDFBox `3.0.3` (automatically counts `total_pages` when uploading PDFs)
  - Database: PostgreSQL (`ddl-auto: none`, schema managed in `app.sql`), H2 (`testImplementation` for automated tests)
- **Frontend (`frontend/`)**:
  - Flutter (Dart SDK `^3.13.2`), MVC architecture (`models/`, `services/`, `controllers/`, `screens/`, `widgets/`, `admin/`)
  - Key packages: `http` (`^1.6.0`), `syncfusion_flutter_pdfviewer` (`^35.1.39`), `file_picker` (`^13.1.0`), `shared_preferences` (`^2.5.6`)
- **AI Lookup Service (`AI/`)**:
  - Python `3.12.7`, FastAPI `0.141.1`, Uvicorn `0.52.4`, Pydantic `2.13.5`, PyMuPDF `1.28.2`, `qdrant-client` `1.19.0`, `requests` `2.34.2`
  - Serves on port `8000` (backend targets `RAG_BASE_URL` env var or defaults to `http://10.10.10.2:8000`), backed by Qdrant (`tai_lieu_pdf`, 1024-d Cosine) and Ollama (`bge-m3` + `llama3.1:8b`), proxied by Spring Boot via `/api/chat/health` and `/api/chat/ask`. See [AI/README.md](AI/README.md) for full setup and run order.

---

## Key Features

### 1. Student App (`frontend/lib/main.dart`)
- **Authentication & Session Persistence (`AuthWrapper`, `UserSession`)**:
  - Registration (requires `@gmail.com` email, password `>= 8` characters, optional 9–11 digit phone number), login, and active-status enforcement (`is_active = false` blocks login).
  - Persists JWT sessions in `SharedPreferences` and validates them on startup via `GET /api/auth/validate-token`.
  - OTP password recovery via SMTP email: 6-digit OTP expires after **1 minute**; once verified, password reset remains valid for **15 minutes**.
- **Home Dashboard (`HomeScreen`)**:
  - **Today's Session (`TodaySessionCard`)**: recommends the first lesson for new users, resumes in-progress lessons, or auto-advances to the next lesson upon completion.
  - **Recent Lessons**: displays up to 6 recently read lessons with valid PDFs.
  - **Notifications (`NotificationBellIcon`, `NotificationBottomSheet`)**: polls every 30 seconds and on app resume.
- **AI Lookup (`SearchScreen`, `AiLookupController`)**:
  - Textbook Q&A with 4 suggested prompts and in-memory session chat history.
  - Animated `Thinking` indicator and character-by-character answer reveal.
  - Maps Qdrant source citations (`nguon`, `trang`, `danh_muc`) to PostgreSQL `subjects`, `lessons`, and `documents`, opening `PdfViewerScreen` directly at the cited page.
- **Subjects & PDF Reader (`DocumentListScreen` -> `SubjectDetailScreen` -> `PdfViewerScreen`)**:
  - Browse subjects ordered by `display_order` and lessons with completion percentages.
  - In-app PDF viewer (`SfPdfViewer.network`) with zoom controls, highest page tracking (`last_position`), periodic 30-second progress sync, and lifecycle pause/exit sync.
  - Automatically marks a lesson as `COMPLETED` (`100%`) once accumulated reading time reaches **60 seconds** (`COMPLETION_READING_THRESHOLD_SECONDS = 60`).
- **Practice & Quizzes (`PracticeScreen` -> `QuizPlayScreen` -> `QuizResultScreen`)**:
  - Featured latest exam banner, keyword search, subject filter dropdown, and status chips (`Tất cả`, `Đã làm`, `Chưa làm`).
  - Timed quiz player with progress bar, question flagging, and navigation drawer; scores on a **100-point scale** upon submission.
  - Result screen showing score, time spent, attempt history, and detailed answer review with explanations and linked lessons.
- **Profile & Settings (`ProfileScreen`)**:
  - Average score bar chart grouped by subject (`ProfileScoreChart`).
  - Profile editing (`ProfileEditScreen`) and password change (`ChangePasswordScreen`).
  - Light/Dark theme switcher (`ThemeService`) persisted per user and synced to backend (`PUT /api/user/settings`).

### 2. Web Admin Portal (`frontend/lib/main_admin.dart`)
- **Responsive Layout (`AdminLayout`, `AdminResponsiveToolbar`)**:
  - Switches the fixed 280px sidebar to an AppBar + Drawer below `900px` width and adapts toolbars below `880px`.
- **User Management (`AdminUserScreen`)**:
  - Search by name/email, filter by role (`USER` / `ADMIN`), single or bulk lock/activate/delete (`ADMIN` accounts are protected from selection, status changes, and deletion).
  - Bulk notification sender (`AdminNotificationDialog`) reading allowed notification types dynamically from PostgreSQL's `chk_notifications_type` constraint.
- **Document & Lesson Management (`AdminDocumentScreen`)**:
  - Subject CRUD (`SubjectDialog`) with auto-incremented `display_order` and automatic re-indexing (`1..N`) on deletion.
  - Lesson CRUD (`LessonDialog`) with `.pdf` upload up to `200MB`, automatic `total_pages` extraction via Apache PDFBox, standardized `Bài <lessonNo>: <title>` naming, automatic `lesson_no` swapping on same-subject collisions, and PDF replacement/removal.
- **Exam Management (`AdminExamScreen`, `AdminExamFormScreen`)**:
  - Create, edit, and single/bulk delete quiz sets linked to subjects with configurable `time_limit`.
  - Question editor with 4 options (`A`/`B`/`C`/`D`), single correct answer selection, explanation text, and optional lesson reference.

---

## Project Structure

```text
learningapp/
├── AI/                                       # Local RAG AI Server (FastAPI + Qdrant + Ollama)
│   ├── README.md                             # Qdrant/Ollama setup, configs & step-by-step run guide
│   ├── requirements.txt                      # Pinned Python 3.12.7 dependencies
│   ├── create_vector_database.py             # Step 1: Create Qdrant collection (tai_lieu_pdf)
│   ├── pipeline_preprocess.py                # Step 2: Parse, clean, chunk & embed PDFs into Qdrant
│   ├── test_retrieval.py                     # Step 3: Verify Qdrant semantic search
│   ├── test_RAG.py                           # Step 4: Verify end-to-end RAG with llama3.1:8b
│   └── main.py                               # Step 5: FastAPI REST server (:8000)
├── app.sql                                   # PostgreSQL schema (14 tables, indexes, triggers)
├── README.md
├── backend/                                  # Spring Boot (Kotlin) REST API
│   ├── build.gradle.kts
│   ├── gradlew / gradlew.bat
│   ├── uploads/documents/                    # Uploaded PDF storage grouped by subject code
│   └── src/
│       ├── main/kotlin/com/learningapp/api/
│       │   ├── config/                       # SecurityConfig
│       │   ├── constant/                     # ApiEndpoints
│       │   ├── controller/                   # 13 REST controllers (User & Admin)
│       │   ├── dto/                          # Request/Response DTOs
│       │   ├── entity/                       # JPA entities matching app.sql
│       │   ├── exception/                    # GlobalExceptionHandler, AiServiceUnavailableException
│       │   ├── repository/                   # Spring Data JPA repositories
│       │   ├── service/                      # Business logic & HttpRagClient
│       │   └── util/                         # FileStorageHelper, JwtUtil, ValidationUtil
│       ├── main/resources/application.yml
│       └── test/                             # 25 JUnit 5 test files (H2 in-memory)
└── frontend/                                 # Flutter Student App & Web Admin Portal
    ├── adb.bat                               # Windows helper for adb reverse tcp:8080 tcp:8080
    ├── app.bat                               # Windows quick-launch for Student App on Chrome (:3000)
    ├── web.bat                               # Windows quick-launch for Web Admin on Chrome (:4000)
    ├── pubspec.yaml
    ├── lib/
    │   ├── main.dart                         # Student app entry point
    │   ├── main_admin.dart                   # Web Admin entry point
    │   ├── config/api_endpoints.dart         # Base URL & static endpoint constants
    │   ├── admin/                            # Admin MVC modules
    │   ├── controllers/                      # Student app controllers
    │   ├── models/                           # Student app models
    │   ├── screens/                          # Student app screens
    │   ├── services/                         # ApiClient, AuthService, ChatService, ThemeService, etc.
    │   ├── utils/                            # AppToast, AppValidator, UrlHelper
    │   └── widgets/                          # Shared widgets
    └── test/                                 # 32 Flutter unit & widget test files
```

---

## Database Setup (`app.sql`)

`app.sql` defines 14 PostgreSQL tables (`users`, `user_settings`, `password_reset_otps`, `notifications`, `subjects`, `documents`, `lessons`, `user_lesson_progress`, `quiz_sets`, `questions`, `quiz_set_questions`, `question_options`, `quiz_attempts`, `quiz_answers`), indexes, and `set_updated_at()` triggers.

**Setup notes:**
1. Execute the DDL statements (lines `1–263` of `app.sql`); lines `267–280` are trailing debug `select *` queries without semicolons.
2. No default admin data seeder exists in the backend. After registering an account via the app or `/api/auth/register`, promote it in PostgreSQL to access the Web Admin Portal:
   ```sql
   UPDATE users SET role = 'ADMIN' WHERE email = 'your_admin@gmail.com';
   ```

---

## Getting Started

### Prerequisites
- **JDK 21** and **PostgreSQL**
- **Flutter SDK** (Dart `^3.13.2`)
- **Android SDK Platform-Tools (`adb`)** (for USB Android deployment)
- *(Optional for AI Lookup)* **Python `3.12.7`**, **Qdrant** (`localhost:6333`), and **Ollama** (`bge-m3` + `llama3.1:8b`) for the RAG AI Server (`AI/`)

### 1. Database & Backend Configuration
1. Create a PostgreSQL database named `app` and initialize the schema using `app.sql`.
2. Update `backend/src/main/resources/application.yml`:
   - `spring.datasource`: PostgreSQL URL (`jdbc:postgresql://localhost:5432/app`), `username`, and `password`.
   - `spring.mail`: Gmail address and App Password for password-reset OTP emails *(if SMTP is unconfigured or fails in development, the backend logs the fallback OTP to the console)*.
   - `app.rag.base-url`: RAG server URL (uses `RAG_BASE_URL` env var or defaults to `http://10.10.10.2:8000`, `120s` timeout).

### 2. Run Backend (Spring Boot)
```powershell
cd backend
.\gradlew.bat bootRun
```
Verify backend and AI server connectivity at:
```text
http://localhost:8080/api/chat/health
```

### 3. Run Student App (`frontend/lib/main.dart`)

`frontend/lib/config/api_endpoints.dart` automatically targets `http://localhost:8080/api` on Web (`kIsWeb`) and `http://127.0.0.1:8080/api` on Mobile/Desktop.

- **Run on Android via USB (`adb reverse`)**:
  ```powershell
  # Option 1: use the helper script in frontend/
  cd frontend
  .\adb.bat

  # Option 2: run adb manually
  adb devices
  adb reverse tcp:8080 tcp:8080

  flutter pub get
  flutter run -t lib/main.dart
  ```
  *(Re-run `adb reverse tcp:8080 tcp:8080` whenever the USB cable is reconnected or the device restarts.)*

- **Preview Student App in Chrome (port `3000`)**:
  ```powershell
  cd frontend
  flutter pub get
  .\app.bat
  ```

### 4. Run Web Admin Portal (`frontend/lib/main_admin.dart`)
```powershell
cd frontend
flutter pub get
.\web.bat
# Or: flutter run -t lib/main_admin.dart -d chrome --web-port 4000
```

### 5. *(Optional)* Run AI RAG Server (`AI/`)
See [AI/README.md](AI/README.md) for full Qdrant installation, Ollama model setup (`bge-m3`, `llama3.1:8b`), configuration details, and the step-by-step script execution order (`create_vector_database.py` -> `pipeline_preprocess.py` -> `test_retrieval.py` -> `test_RAG.py` -> `main.py`).
```powershell
cd AI
pip install -r requirements.txt
python main.py
```

---

## REST API Overview

| Module | Base Path | Main Endpoints |
| --- | --- | --- |
| **Auth** | `/api/auth` | `POST /register`, `POST /login`, `POST /forgot-password`, `POST /verify-otp`, `POST /reset-password`, `GET /validate-token` |
| **Home** | `/api/home` | `GET /dashboard?userId=...` |
| **Subjects & Progress** | `/api/subjects` | `GET /`, `GET /{id}/lessons`, `POST /lessons/{lessonId}/progress?userId=...`, `GET /lessons/{lessonId}/next` |
| **Documents** | `/api/documents` | `GET/HEAD /{id}/file`, `GET/HEAD /files/**` |
| **Profile & Settings** | `/api/user` | `GET/PUT /profile`, `PUT /change-password`, `GET/PUT /settings`, `GET /statistics` |
| **Notifications** | `/api/notifications` | `GET /?userId=...&limit=30`, `GET /unread-count?userId=...`, `PUT /mark-read?userId=...` |
| **Practice & Quiz** | `/api/practice` | `GET /dashboard`, `GET /exams/{id}/play`, `POST /exams/{id}/submit`, `GET /exams/{id}/attempts`, `GET /attempts/{attemptId}/review` |
| **AI Lookup** | `/api/chat` | `GET /health`, `POST /ask` |
| **Admin** | `/api/admin` | `/users` (GET, PUT status, bulk-status, DELETE, bulk-delete), `/notifications` (GET types, POST send), `/subjects` (CRUD), `/lessons` (CRUD + multipart PDF), `/exams` (CRUD + bulk-delete) |

---

## Testing

### Backend (25 JUnit 5 test files — H2 in-memory)
```powershell
cd backend
.\gradlew.bat test
```

### Frontend (32 Flutter unit & widget test files)
```powershell
cd frontend
flutter analyze
flutter test
```

---

## Technical Notes

- **Ephemeral In-Memory JWT Secret (`JwtUtil.kt`)**: The backend generates a random `sessionBootSecret` in RAM on each startup (`app.security.jwt.secret` in `application.yml` is currently unused). Restarting the backend invalidates all existing JWTs and requires users to log in again.
- **Security Configuration (`SecurityConfig.kt`)**: `SecurityFilterChain` currently permits all requests (`permitAll()`) without a backend JWT filter; session and role checks (`USER` / `ADMIN`) are handled via `/api/auth/validate-token` and `AuthWrapper` on the client.
- **PDF Storage (`FileStorageHelper.kt`)**: Automatically resolves `backend/uploads/documents` (or `uploads/documents` depending on the working directory at launch), which is excluded from version control via `.gitignore`.
