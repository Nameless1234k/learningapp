package com.learningapp.api.service

import com.learningapp.api.dto.chat.RagAskPayload
import com.learningapp.api.dto.chat.RagAskResponse
import com.learningapp.api.exception.AiServiceUnavailableException
import org.springframework.beans.factory.annotation.Value
import org.springframework.http.MediaType
import org.springframework.http.client.SimpleClientHttpRequestFactory
import org.springframework.stereotype.Component
import org.springframework.web.client.RestClient
import org.springframework.web.client.RestClientException

interface RagClient {
    fun ask(payload: RagAskPayload): RagAskResponse
    fun checkHealth(): Boolean
    fun baseUrl(): String
}

@Component
class HttpRagClient(
    @Value("\${app.rag.base-url:http://10.10.10.2:8000}")
    private val ragBaseUrl: String,

    @Value("\${app.rag.timeout-seconds:120}")
    private val timeoutSeconds: Int
) : RagClient {

    private val normalizedBaseUrl: String = ragBaseUrl.trimEnd('/')

    private val restClient: RestClient by lazy {
        val factory = SimpleClientHttpRequestFactory().apply {
            setConnectTimeout(5000)
            setReadTimeout(timeoutSeconds.coerceAtLeast(10) * 1000)
        }
        RestClient.builder()
            .baseUrl(normalizedBaseUrl)
            .requestFactory(factory)
            .build()
    }

    private val healthClient: RestClient by lazy {
        val factory = SimpleClientHttpRequestFactory().apply {
            setConnectTimeout(3000)
            setReadTimeout(3000)
        }
        RestClient.builder()
            .baseUrl(normalizedBaseUrl)
            .requestFactory(factory)
            .build()
    }

    override fun ask(payload: RagAskPayload): RagAskResponse {
        return try {
            restClient.post()
                .uri("/api/rag/ask")
                .contentType(MediaType.APPLICATION_JSON)
                .body(payload)
                .retrieve()
                .body(RagAskResponse::class.java)
                ?: throw AiServiceUnavailableException("Máy chủ AI ($normalizedBaseUrl) trả về phản hồi rỗng.")
        } catch (ex: AiServiceUnavailableException) {
            throw ex
        } catch (ex: RestClientException) {
            throw AiServiceUnavailableException(
                "Không thể kết nối tới máy chủ AI ($normalizedBaseUrl). Vui lòng kiểm tra dây mạng RJ45 và FastAPI trên máy AI.",
                ex
            )
        }
    }

    override fun checkHealth(): Boolean {
        return try {
            val body = healthClient.get()
                .uri("/health")
                .retrieve()
                .body(Map::class.java)
            body?.get("status")?.toString()?.equals("ok", ignoreCase = true) == true
        } catch (_: Exception) {
            false
        }
    }

    override fun baseUrl(): String = normalizedBaseUrl
}
