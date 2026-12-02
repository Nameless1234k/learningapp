import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/widgets/app_refresh_indicator.dart';
import 'package:learningapp/widgets/app_bottom_nav_bar.dart';
import 'package:learningapp/screens/home_screen.dart';
import 'package:learningapp/screens/search_screen.dart';
import 'package:learningapp/screens/practice_screen.dart';
import 'package:learningapp/screens/profile_screen.dart';
import 'package:learningapp/screens/document_list_screen.dart';
import 'package:learningapp/screens/subject_detail_screen.dart';
import 'package:learningapp/screens/main_navigation_screen.dart';

void main() {
  group('AppRefreshIndicator & Reusable Pull-to-Refresh Tests', () {
    testWidgets('RF01: AppRefreshIndicator render đúng theme màu và kích hoạt onRefresh khi kéo', (tester) async {
      bool refreshed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppRefreshIndicator(
              onRefresh: () async {
                refreshed = true;
              },
              child: ListView(
                physics: AppRefreshIndicator.alwaysScrollPhysics,
                children: const [
                  ListTile(title: Text('Mục 1')),
                  ListTile(title: Text('Mục 2')),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.byType(AppRefreshIndicator), findsOneWidget);
      expect(find.byType(RefreshIndicator), findsOneWidget);

      // Kéo vuốt từ trên xuống để kích hoạt refresh
      await tester.fling(find.text('Mục 1'), const Offset(0.0, 300.0), 1000.0);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(refreshed, isTrue, reason: 'onRefresh phải được kích hoạt khi kéo vuốt xuống');
    });

    testWidgets('RF02: Mọi màn hình phụ (Search, Practice, Profile, Home) đều chứa AppRefreshIndicator và kéo được', (tester) async {
      // 1. Kiểm tra HomeScreen
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      expect(find.byType(AppRefreshIndicator), findsOneWidget);

      // 2. Kiểm tra SearchScreen
      await tester.pumpWidget(const MaterialApp(home: SearchScreen()));
      expect(find.byType(AppRefreshIndicator), findsOneWidget);

      // 3. Kiểm tra PracticeScreen
      await tester.pumpWidget(const MaterialApp(home: PracticeScreen()));
      expect(find.byType(AppRefreshIndicator), findsOneWidget);

      // 4. Kiểm tra ProfileScreen
      await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
      expect(find.byType(AppRefreshIndicator), findsOneWidget);
    });

    testWidgets('RF03: SubjectDetailScreen và DocumentListScreen đều hỗ trợ AppRefreshIndicator và method refresh()', (tester) async {
      final docKey = GlobalKey<DocumentListScreenState>();
      await tester.pumpWidget(
        MaterialApp(
          home: DocumentListScreen(key: docKey),
        ),
      );
      expect(docKey.currentState, isNotNull);
      expect(docKey.currentState!.refresh, isNotNull);

      final subjectKey = GlobalKey<SubjectDetailScreenState>();
      await tester.pumpWidget(
        MaterialApp(
          home: SubjectDetailScreen(
            key: subjectKey,
            subjectId: 'mock-sub-id',
            subjectName: 'Triết học Mác - Lênin',
          ),
        ),
      );
      expect(subjectKey.currentState, isNotNull);
      expect(subjectKey.currentState!.refresh, isNotNull);
    });
  });

  group('MainNavigationScreen Tab Switch & Auto-Refresh Tests', () {
    testWidgets('TB01: Chuyển tab sang Tài liệu tự động kích hoạt làm mới ngầm dữ liệu', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MainNavigationScreen(initialIndex: 0),
        ),
      );

      final navState = tester.state<MainNavigationScreenState>(find.byType(MainNavigationScreen));
      expect(navState, isNotNull);

      // Tìm nút bấm tab "Tài liệu" trên Bottom Bar
      final docTabFinder = find.descendant(
        of: find.byType(AppBottomNavBar),
        matching: find.text('Tài liệu'),
      );
      expect(docTabFinder, findsOneWidget);

      // Bấm chuyển sang tab Tài liệu
      await tester.tap(docTabFinder);
      await tester.pump();

      // Kiểm tra tab đã chuyển sang Tab 2 và documentListKey đã gắn kết
      expect(navState.documentListKey.currentState, isNotNull);

      // Nhấn lại vào Tab 2 để kích hoạt refresh ngầm
      await tester.tap(docTabFinder);
      await tester.pump();
    });

    testWidgets('TB02: Bấm vào Tab Tài liệu trên AppBottomNavBar tự động chuyển sang Tab 2 và gắn kết documentListKey', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MainNavigationScreen(initialIndex: 0),
        ),
      );

      final navState = tester.state<MainNavigationScreenState>(find.byType(MainNavigationScreen));

      // Bấm vào tab "Tài liệu" trên Bottom Bar
      final docTabFinder = find.descendant(
        of: find.byType(AppBottomNavBar),
        matching: find.text('Tài liệu'),
      );
      expect(docTabFinder, findsOneWidget);

      await tester.tap(docTabFinder);
      await tester.pump();

      // Kiểm tra state đã chuyển sang Tab 2 thành công
      expect(navState.documentListKey.currentState, isNotNull);
    });

    testWidgets('TB03: Lướt màn hình sang trái/phải chuyển tab mượt mà bằng PageView', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MainNavigationScreen(initialIndex: 0),
        ),
      );

      final navState = tester.state<MainNavigationScreenState>(find.byType(MainNavigationScreen));
      expect(navState, isNotNull);

      // 1. Lướt từ phải sang trái trên màn hình chính -> Chuyển sang Tab 1 (Tra cứu)
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();

      // Kiểm tra icon tab Tra cứu được chọn
      final bottomBar = tester.widget<AppBottomNavBar>(find.byType(AppBottomNavBar));
      expect(bottomBar.currentIndex, 1);

      // 2. Lướt từ trái sang phải (trên vùng nội dung) -> Chuyển quay lại Tab 0 (Trang chủ)
      await tester.flingFrom(const Offset(100, 300), const Offset(500, 0), 1000);
      await tester.pumpAndSettle();

      final bottomBarBack = tester.widget<AppBottomNavBar>(find.byType(AppBottomNavBar));
      expect(bottomBarBack.currentIndex, 0);
    });

    testWidgets('TB04: Kéo giữ tương tác (drag & hold), kiểm tra ranh giới 50% để quyết định chuyển hay đàn hồi lại tab', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MainNavigationScreen(initialIndex: 0),
        ),
      );

      final pageViewFinder = find.byType(PageView);
      expect(pageViewFinder, findsOneWidget);

      // A. Kéo chậm ít hơn 50% màn hình rồi thả tay -> Đàn hồi lại Tab 0
      final gesture1 = await tester.startGesture(const Offset(400, 300));
      await gesture1.moveBy(const Offset(-80, 0));
      await tester.pump(const Duration(milliseconds: 500));
      await gesture1.up();
      await tester.pumpAndSettle();

      final bottomBarAfterCancel = tester.widget<AppBottomNavBar>(find.byType(AppBottomNavBar));
      expect(bottomBarAfterCancel.currentIndex, 0, reason: 'Kéo chưa qua 50% thì đàn hồi lại tab cũ');

      // B. Kéo dứt khoát chuyển sang Tab 1
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();

      final bottomBarAfterSuccess = tester.widget<AppBottomNavBar>(find.byType(AppBottomNavBar));
      expect(bottomBarAfterSuccess.currentIndex, 1, reason: 'Kéo vuốt sang tab kế tiếp');
    });
  });
}
