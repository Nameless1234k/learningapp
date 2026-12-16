package com.learningapp.api.util

import org.springframework.web.multipart.MultipartFile
import java.io.File
import java.net.URLDecoder
import java.nio.charset.StandardCharsets
import java.text.Normalizer

/**
 * =========================================================================================
 * [TÊN FILE]: FileStorageHelper.kt
 * [VỊ TRÍ]: backend/src/main/kotlin/com/learningapp/api/util/FileStorageHelper.kt
 * [TẦNG KIẾN TRÚC]: Utility Helper (Ponytail DRY - Dùng chung cho Lesson, Document & Serve File)
 * [MỤC ĐÍCH]: Quản lý tập trung lưu trữ, kiểm tra định dạng/dung lượng, định vị và xóa file PDF.
 * =========================================================================================
 */
object FileStorageHelper {

    const val MAX_PDF_FILE_SIZE: Long = 200L * 1024 * 1024 // 200 MB

    val uploadDir: File by lazy {
        val currentDir = File(System.getProperty("user.dir"))
        val candidateInBackend = File(currentDir, "backend/uploads/documents")
        val candidateDirect = File(currentDir, "uploads/documents")
        val dir = when {
            candidateInBackend.exists() -> candidateInBackend
            candidateDirect.exists() -> candidateDirect
            else -> candidateDirect.apply { mkdirs() }
        }
        if (!dir.exists()) dir.mkdirs()
        dir
    }

    /**
     * Tìm kiếm file PDF an toàn theo đường dẫn hoặc tên file
     */
    fun findPdfFile(pathOrName: String?): File? {
        if (pathOrName.isNullOrBlank()) return null
        val decoded = try {
            URLDecoder.decode(pathOrName, StandardCharsets.UTF_8.name())
        } catch (_: Exception) {
            pathOrName
        }
        val cleanPath = decoded.trim()
            .removePrefix("/")
            .removePrefix("api/documents/files/")
            .removePrefix("documents/files/")

        val targetFile = File(uploadDir, cleanPath)
        if (targetFile.canonicalPath.startsWith(uploadDir.canonicalPath) && targetFile.exists() && targetFile.isFile) {
            return targetFile
        }

        val normalizedTarget = Normalizer.normalize(File(cleanPath).name.trim(), Normalizer.Form.NFC)
        val found = uploadDir.walkTopDown().firstOrNull { file ->
            if (!file.isFile) return@firstOrNull false
            val normalizedFileName = Normalizer.normalize(file.name.trim(), Normalizer.Form.NFC)
            normalizedFileName.equals(normalizedTarget, ignoreCase = true)
        }
        if (found != null) {
            return found
        }

        val lessonNumberMatch = Regex("""(?i)bài\s*(\d+)""").find(normalizedTarget)
        if (lessonNumberMatch != null) {
            val num = lessonNumberMatch.groupValues[1]
            val foundByNum = uploadDir.walkTopDown().firstOrNull { file ->
                file.isFile && file.name.endsWith(".pdf", ignoreCase = true) &&
                        Regex("""(?i)bài\s*0*$num\b""").containsMatchIn(file.name)
            }
            if (foundByNum != null) {
                return foundByNum
            }
        }
        return null
    }

    /**
     * Tính toán dung lượng tệp tin theo Bytes và MB
     */
    fun calculateFileSize(filePath: String?, fileName: String?): Pair<Long?, Double?> {
        val file = findPdfFile(filePath) ?: findPdfFile(fileName)
        if (file == null || !file.exists()) return Pair(null, null)
        val bytes = file.length()
        val mb = Math.round((bytes.toDouble() / (1024.0 * 1024.0)) * 10.0) / 10.0
        return Pair(bytes, mb)
    }

    /**
     * Kiểm tra định dạng .pdf, giới hạn <= 200 MB và lưu MultipartFile vào thư mục môn học.
     * Trả về Triple(destFile, originalName, publicFilePath).
     */
    fun validateAndStorePdf(file: MultipartFile, subjectCode: String): Triple<File, String, String> {
        val originalName = file.originalFilename ?: "tailieu.pdf"
        if (!originalName.lowercase().endsWith(".pdf")) {
            throw IllegalArgumentException("Chỉ chấp nhận file định dạng PDF!")
        }
        if (file.size > MAX_PDF_FILE_SIZE) {
            throw IllegalArgumentException("chỉ chấp nhận file PDF tối đa 200 MB")
        }

        val subDir = File(uploadDir, subjectCode)
        if (!subDir.exists()) {
            subDir.mkdirs()
        }

        val sanitizedOriginal = originalName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
        val finalFileName = "${System.currentTimeMillis()}_$sanitizedOriginal"
        val destFile = File(subDir, finalFileName)
        file.transferTo(destFile)

        val publicPath = "/api/documents/files/$subjectCode/$finalFileName"
        return Triple(destFile, originalName, publicPath)
    }

    /**
     * Xóa tệp vật lý trên ổ đĩa một cách an toàn (chống Path Traversal).
     */
    fun deletePhysicalFile(filePath: String?) {
        if (filePath.isNullOrBlank()) return
        val cleanPath = filePath.trim()
            .removePrefix("/")
            .removePrefix("api/documents/files/")
            .removePrefix("documents/files/")
        val targetFile = File(uploadDir, cleanPath)
        if (targetFile.canonicalFile.toPath().startsWith(uploadDir.canonicalFile.toPath()) && targetFile.isFile) {
            targetFile.delete()
        }
    }
}
