import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:learningapp/controllers/ai_lookup_controller.dart';
import 'package:learningapp/screens/search_screen.dart';
import 'package:learningapp/services/api_client.dart';
import 'package:learningapp/services/chat_service.dart';

void main() {
  group('SearchScreen AI Lookup Tests', () {
    testWidgets('Hiển thị màn hình chờ với 4 gợi ý và trả lời kèm trích dẫn khi bấm gợi ý', (tester) async {
      final completer = Completer<http.Response>();
      final mockClient = MockClient((request) async {
        expect(request.url.path, endsWith('/api/chat/ask'));
        return completer.future;
      });

      final controller = AiLookupController(
        chatService: ChatService(apiClient: ApiClient(client: mockClient)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SearchScreen(controller: controller),
        ),
      );

      // Kiểm tra giao diện chờ ban đầu khớp ảnh mẫu
      expect(find.text('Tra cứu'), findsOneWidget);
      expect(find.text('Hỏi đáp có trích dẫn'), findsOneWidget);
      expect(find.text('Hỏi bất cứ điều gì về lý luận'), findsOneWidget);
      expect(find.text('Phân biệt vật chất và ý thức'), findsOneWidget);
      expect(find.text('Giá trị thặng dư là gì?'), findsOneWidget);

      // Bấm vào gợi ý đầu tiên -> hiện loading "Thinking" kiểu Claude
      await tester.tap(find.text('Phân biệt vật chất và ý thức'));
      await tester.pump();

      expect(find.text('Thinking'), findsOneWidget);

      // Hoàn tất response từ backend
      completer.complete(
        http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'answer': 'Vật chất là cái có trước, ý thức là cái có sau.',
              'citations': [
                {
                  'title': 'Triết học Mác - Lênin',
                  'lessonLabel': 'Bài 1 - tr. 20',
                  'sourceFile': 'triết học mác-lênin.pdf',
                  'page': 20,
                  'excerpt': 'Vật chất quyết định nguồn gốc của ý thức.',
                  'score': 0.85,
                  'documentId': '11111111-1111-1111-1111-111111111111',
                  'filePath': '/api/documents/11111111-1111-1111-1111-111111111111/file',
                },
              ],
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );

      // Sau 1 nhịp ngắn: chữ đang chạy dần và chưa hiện Trích dẫn ngay
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Trích dẫn'), findsNothing);

      // Chờ hiệu ứng gõ chữ chạy xong hết -> hiện đầy đủ câu trả lời và Trích dẫn
      await tester.pumpAndSettle();

      expect(find.text('Vật chất là cái có trước, ý thức là cái có sau.'), findsOneWidget);
      expect(find.text('Trích dẫn'), findsOneWidget);
      expect(find.text('Mở giáo trình'), findsOneWidget);
      expect(find.textContaining('Triết học Mác - Lênin', findRichText: true), findsOneWidget);
    });

    testWidgets('Hiển thị thông báo lỗi thân thiện khi máy chủ AI không phản hồi', (tester) async {
      final mockClient = MockClient((request) async {
        return http.Response.bytes(
          utf8.encode(jsonEncode({'success': false, 'message': 'Máy chủ AI tạm ngưng.'})),
          503,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final controller = AiLookupController(
        chatService: ChatService(apiClient: ApiClient(client: mockClient)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SearchScreen(controller: controller),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Giá trị thặng dư là gì?');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();

      expect(find.text('Máy chủ AI tạm ngưng.'), findsOneWidget);
    });
  });
}
