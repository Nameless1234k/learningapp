package com.learningapp.api.controller

import com.learningapp.api.constant.ApiEndpoints
import com.learningapp.api.dto.chat.ChatAskRequest
import com.learningapp.api.service.ChatService
import jakarta.validation.Valid
import org.springframework.http.ResponseEntity
import org.springframework.web.bind.annotation.*

@RestController
@RequestMapping(ApiEndpoints.Chat.BASE)
@CrossOrigin(origins = ["*"])
class ChatController(
    private val chatService: ChatService
) {

    @GetMapping(ApiEndpoints.Chat.HEALTH)
    fun checkHealth() = ResponseEntity.ok(chatService.checkHealth())

    @PostMapping(ApiEndpoints.Chat.ASK)
    fun askQuestion(@Valid @RequestBody request: ChatAskRequest) =
        ResponseEntity.ok(chatService.askQuestion(request))
}
