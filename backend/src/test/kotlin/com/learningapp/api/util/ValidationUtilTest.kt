package com.learningapp.api.util

import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.DisplayName
import org.junit.jupiter.api.Test

class ValidationUtilTest {

    @Test
    @DisplayName("TC-VAL-01: validateRequired ném ngoại lệ khi có trường null hoặc rỗng")
    fun testValidateRequired() {
        assertDoesNotThrow {
            ValidationUtil.validateRequired("email" to "test@gmail.com", "name" to "Huy")
        }

        val ex = assertThrows(IllegalArgumentException::class.java) {
            ValidationUtil.validateRequired("email" to "", "name" to "Huy")
        }
        assertEquals("Vui lòng nhập đầy đủ thông tin", ex.message)
    }

    @Test
    @DisplayName("TC-VAL-02: validateNames kiểm tra họ tên và giới hạn độ dài")
    fun testValidateNames() {
        assertDoesNotThrow {
            ValidationUtil.validateNames("Huy", "Lê Anh")
        }

        // Tên quá 50 ký tự
        val longFirst = "A".repeat(51)
        val ex1 = assertThrows(IllegalArgumentException::class.java) {
            ValidationUtil.validateNames(longFirst, "Lê")
        }
        assertEquals("Tên không được vượt quá 50 ký tự!", ex1.message)

        // Họ quá 80 ký tự
        val longLast = "B".repeat(81)
        val ex2 = assertThrows(IllegalArgumentException::class.java) {
            ValidationUtil.validateNames("Huy", longLast)
        }
        assertEquals("Họ và tên đệm không được vượt quá 80 ký tự!", ex2.message)
    }

    @Test
    @DisplayName("TC-VAL-03: validateEmail chỉ chấp nhận định dạng @gmail.com hợp lệ")
    fun testValidateEmail() {
        assertDoesNotThrow {
            ValidationUtil.validateEmail("user.name123@gmail.com")
        }

        assertThrows(IllegalArgumentException::class.java) {
            ValidationUtil.validateEmail("user@yahoo.com")
        }

        assertThrows(IllegalArgumentException::class.java) {
            ValidationUtil.validateEmail("plainaddress")
        }

        assertThrows(IllegalArgumentException::class.java) {
            ValidationUtil.validateEmail("@gmail.com")
        }
    }

    @Test
    @DisplayName("TC-VAL-04: validatePhone kiểm tra định dạng 9 đến 11 chữ số")
    fun testValidatePhone() {
        assertDoesNotThrow {
            ValidationUtil.validatePhone(null)
            ValidationUtil.validatePhone("")
            ValidationUtil.validatePhone("0912345678") // 10 số
            ValidationUtil.validatePhone("09123456789") // 11 số
        }

        assertThrows(IllegalArgumentException::class.java) {
            ValidationUtil.validatePhone("12345") // Quá ngắn
        }

        assertThrows(IllegalArgumentException::class.java) {
            ValidationUtil.validatePhone("0912345678999") // Quá dài
        }

        assertThrows(IllegalArgumentException::class.java) {
            ValidationUtil.validatePhone("09123abc78") // Chứa chữ
        }
    }

    @Test
    @DisplayName("TC-VAL-05: validatePassword và validatePasswordMatch")
    fun testValidatePassword() {
        assertDoesNotThrow {
            ValidationUtil.validatePassword("password123")
            ValidationUtil.validatePasswordMatch("password123", "password123")
        }

        val exShort = assertThrows(IllegalArgumentException::class.java) {
            ValidationUtil.validatePassword("1234567") // 7 ký tự
        }
        assertEquals("Mật khẩu phải dài ít nhất 8 ký tự", exShort.message)

        val exMismatch = assertThrows(IllegalArgumentException::class.java) {
            ValidationUtil.validatePasswordMatch("pass1", "pass2")
        }
        assertEquals("Mật khẩu xác nhận không khớp", exMismatch.message)
    }
}
