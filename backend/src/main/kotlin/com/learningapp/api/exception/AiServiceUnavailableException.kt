package com.learningapp.api.exception

class AiServiceUnavailableException(
    message: String,
    cause: Throwable? = null
) : RuntimeException(message, cause)
