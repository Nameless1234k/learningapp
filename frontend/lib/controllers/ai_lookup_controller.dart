import 'package:flutter/material.dart';
import '../models/chat_lookup_model.dart';
import '../services/chat_service.dart';

// =========================================================================================
// [TÊN FILE: ai_lookup_controller.dart]
// [VỊ TRÍ]: lib/controllers/ai_lookup_controller.dart
// [MỤC ĐÍCH]: Controller quản lý hội thoại Tra cứu AI trong RAM theo phiên chạy app.
// =========================================================================================

class AiLookupController extends ChangeNotifier {
  static const List<String> suggestedQuestions = [
    'Phân biệt vật chất và ý thức',
    'Giá trị thặng dư là gì?',
    'Vì sao quá trình quá độ là tất yếu',
    'Nội dung sứ mệnh lịch sử của giai cấp công nhân',
  ];

  final ChatService _chatService;

  AiLookupController({ChatService? chatService})
      : _chatService = chatService ?? ChatService();

  final List<ChatMessageModel> _messages = [];
  bool _isLoading = false;

  List<ChatMessageModel> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;

  Future<void> sendQuestion(String rawText) async {
    final question = rawText.trim();
    if (question.isEmpty || _isLoading) return;

    final nowId = DateTime.now().microsecondsSinceEpoch.toString();
    _messages.add(
      ChatMessageModel(
        id: 'u_$nowId',
        isUser: true,
        text: question,
      ),
    );
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _chatService.askQuestion(question);
      _messages.add(
        ChatMessageModel(
          id: 'a_$nowId',
          isUser: false,
          text: result.answer,
          citations: result.citations,
          primaryDocument: result.primaryDocument,
          animateReveal: true,
        ),
      );
    } catch (e) {
      final friendlyMsg = e.toString().replaceFirst('Exception: ', '').trim();
      _messages.add(
        ChatMessageModel(
          id: 'err_$nowId',
          isUser: false,
          text: friendlyMsg.isNotEmpty
              ? friendlyMsg
              : 'Không thể kết nối tới hệ thống tra cứu AI. Vui lòng thử lại.',
          isError: true,
        ),
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void markRevealCompleted(String messageId) {
    final idx = _messages.indexWhere((m) => m.id == messageId);
    if (idx == -1 || !_messages[idx].animateReveal) return;
    _messages[idx] = _messages[idx].copyWith(animateReveal: false);
  }
}
