# Learning App

A full-stack political theory learning, practice, and AI-assisted document lookup platform consisting of a **Spring Boot (Kotlin)** REST API backend, a **Flutter** cross-platform student mobile app and Web Admin portal, and a **RAG AI Server** integration (FastAPI + Qdrant + Ollama).

---

## Tech Stack

- **Backend (`backend/`)**: Kotlin 2.1.10, Java 21, Spring Boot 3.3.5 (Web, Data JPA, Validation, Mail, Security), JWT (`jjwt` 0.12.6), Apache PDFBox 3.0.3, PostgreSQL, H2 (test database).
- **Frontend (`frontend/`)**: Flutter (Dart SDK `^3.13.2`), MVC architecture (`models/`, `services/`, `controllers/`, `screens/`, `widgets/`), `http`, `syncfusion_flutter_pdfviewer`, `file_picker`, `shared_preferences`.
- **AI Lookup Service (External RAG Server)**: FastAPI service (`/health`, `/api/rag/ask`, `/api/rag/search`) backed by Qdrant vector search and Ollama (`bge-m3` + `llama3.1:8b`), proxied by Spring Boot (`/api/chat/ask`, `/api/chat/health`).

---

## Key Features

### Student Mobile App (`frontend/lib/main.dart`)
- **Authentication**: Registration, login, JWT session persistence, and OTP-based password recovery/reset.
- **Home Dashboard**: Today's learning session recommendation, recent lessons, and notification bell.
- **AI Lookup (`Tra cứu`)**:
  - Question-answering over course textbooks with suggested prompts and in-session conversation history.
  - Animated `Thinking` status indicator and progressive text reveal.
  - Automatic citation mapping from Qdrant results to PostgreSQL `subjects`, `lessons`, and `documents`, opening `PdfViewerScreen` directly at the cited page.
- **Documents & Lessons**: Subject/lesson browsing and in-app PDF viewer with automatic reading time & page progress tracking (completes at the 60-second reading threshold).
- **Practice & Quizzes**: Quiz dashboard with status filters, interactive quiz player with timer, instant scoring, and detailed answer review.
- **Profile & Settings**: Score analytics chart, profile editing, password change, and Light/Dark theme persistence.

### Web Admin Portal (`frontend/lib/main_admin.dart`)
- **Responsive Layout**: Adaptive sidebar/drawer (`AdminLayout`, `AdminResponsiveToolbar`) that scales cleanly across desktop zoom levels and narrower viewports without overflow.
- **User Management**: Search, role filtering, lock/activate/delete accounts, and bulk notifications.
- **Document Management**: Manage subjects and lessons, upload PDFs with automatic page counting.
- **Exam Management**: Create, edit, and delete practice exams, questions, options, explanations, and lesson references.

---

## Project Structure

```text
learning_app/
├── app.sql                         # PostgreSQL database schema
├── app.bat / web.bat               # Windows quick-launch scripts for Flutter targets
├── backend/                        # Spring Boot (Kotlin) REST API & unit/integration tests
│   └── src/
│       ├── main/kotlin/com/learningapp/api/
│       ├── main/resources/application.yml
│       └── test/kotlin/com/learningapp/api/
└── frontend/                       # Flutter Mobile App & Web Admin Portal
    ├── lib/
    │   ├── main.dart               # Student mobile app entry point
    │   ├── main_admin.dart         # Web admin entry point
    │   ├── admin/                  # Admin MVC modules (controllers, models, screens, widgets)
    │   ├── config/api_endpoints.dart
    │   ├── controllers/
    │   ├── models/
    │   ├── screens/
    │   ├── services/
    │   ├── utils/
    │   └── widgets/
    └── test/                       # Flutter unit & widget tests
```

---

## Getting Started

### Prerequisites
- **JDK 21** and **PostgreSQL**
- **Flutter SDK** (Dart `^3.13.2`) and **Android SDK Platform-Tools (`adb`)** for USB Android deployment
- *(Optional for AI Lookup)* FastAPI RAG server running on port `8000` (e.g., `http://10.10.10.2:8000` over Ethernet LAN or `RAG_BASE_URL`)

### 1. Database Setup (PostgreSQL)
1. Create a PostgreSQL database named `app`.
2. Execute `app.sql` to initialize the tables.
3. Update database, mail, and `app.rag.base-url` settings in `backend/src/main/resources/application.yml` (or provide `RAG_BASE_URL`).

### 2. Run Backend (Spring Boot)
```powershell
cd backend
.\gradlew.bat bootRun
```
Verify backend and AI server connectivity at `http://localhost:8080/api/chat/health`.

### 3. Run Student App on Android via USB (`adb reverse`)
`frontend/lib/config/api_endpoints.dart` targets `http://127.0.0.1:8080/api` on mobile so traffic tunnels directly over USB:
```powershell
adb devices
adb reverse tcp:8080 tcp:8080

cd frontend
flutter pub get
flutter run -t lib/main.dart
```
*(Re-run `adb reverse tcp:8080 tcp:8080` whenever the USB cable is reconnected or the phone restarts.)*

### 4. Run Web Admin Portal
```powershell
cd frontend
flutter pub get
flutter run -t lib/main_admin.dart -d chrome
```

---

## Running Tests

### Backend Tests
```powershell
cd backend
.\gradlew.bat test
```

### Frontend Static Analysis & Tests
```powershell
cd frontend
flutter analyze
flutter test
```
