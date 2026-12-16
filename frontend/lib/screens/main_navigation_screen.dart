import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../models/home_dashboard_model.dart';
import '../utils/lesson_title_helper.dart';
import '../widgets/app_bottom_nav_bar.dart';
import 'home_screen.dart';
import 'search_screen.dart';
import 'document_list_screen.dart';
import 'practice_screen.dart';
import 'profile_screen.dart';
import 'subject_detail_screen.dart';

// =========================================================================================
// [TÊN FILE: main_navigation_screen.dart]
// [VỊ TRÍ]: lib/screens/main_navigation_screen.dart
// [MÔ HÌNH KIẾN TRÚC]: MVC (Màn hình điều phối Navigation chính):
// - Quản lý IndexedStack cho 5 màn hình tương ứng 5 Tabs.
// - Tái sử dụng View Component AppBottomNavBar.
// - Tự động đồng bộ và nạp lại ngầm dữ liệu Trang chủ và Danh sách tài liệu khi chuyển tab.
// - Luồng Tài liệu chuẩn (Môn học -> Bài học -> PDF):
//   Khi bấm "Vào học" / "Tiếp tục học" từ Trang chủ, ứng dụng chuyển sang Tab Tài liệu và
//   mở Bài học, để khi học viên thoát PDF sẽ ra Bài học, và thoát Bài học sẽ ra đúng Môn học!
// =========================================================================================

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigationScreen> createState() => MainNavigationScreenState();
}

class MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _currentIndex;
  late final PageController pageController;

  /// GlobalKey quản lý state màn hình Trang chủ để kích hoạt làm mới Phiên học hôm nay khi chuyển tab
  final GlobalKey<HomeScreenState> homeScreenKey = GlobalKey<HomeScreenState>();

  /// GlobalKey quản lý state màn hình Danh sách tài liệu để kích hoạt làm mới khi chuyển tab
  final GlobalKey<DocumentListScreenState> documentListKey = GlobalKey<DocumentListScreenState>();

  /// GlobalKey quản lý state màn hình Cá nhân để cập nhật biểu đồ thống kê khi làm bài xong
  final GlobalKey<ProfileScreenState> profileScreenKey = GlobalKey<ProfileScreenState>();

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    pageController = PageController(initialPage: _currentIndex);

    _screens = [
      // Tab 0: Trang chủ (kèm callback chuyển sang luồng Tài liệu khi học)
      HomeScreen(
        key: homeScreenKey,
        onSwitchTab: _switchToTab,
        onOpenSessionInDocumentTab: _openTodaySessionInDocumentTab,
      ),
      // Tab 1: Tra cứu
      const SearchScreen(),
      // Tab 2: Tài liệu (Screen 9 - Danh sách môn học)
      DocumentListScreen(key: documentListKey),
      // Tab 3: Luyện tập
      PracticeScreen(
        onQuizCompleted: () {
          profileScreenKey.currentState?.refreshStatistics();
        },
      ),
      // Tab 4: Cá nhân
      ProfileScreen(key: profileScreenKey),
    ];
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  /// Chuyển tab và tự động đồng bộ/làm mới dữ liệu mới nhất
  void _switchToTab(int index) {
    if (_currentIndex == index) return;
    final prevIndex = _currentIndex;
    setState(() {
      _currentIndex = index;
    });
    if (pageController.hasClients) {
      pageController.jumpToPage(index);
    }
    _triggerTabRefresh(prevIndex, index);
  }

  /// Khi người dùng vuốt/kéo màn hình sang trang khác (PageView)
  void _onPageChanged(int index) {
    if (_currentIndex == index) return;
    final prevIndex = _currentIndex;
    setState(() {
      _currentIndex = index;
    });
    _triggerTabRefresh(prevIndex, index);
  }

  /// Kích hoạt làm mới ngầm khi chuyển vào tab tương ứng
  void _triggerTabRefresh(int prevIndex, int newIndex) {
    // Nếu chuyển từ Tab 2 (Tài liệu) sang bất kỳ tab nào, hoặc chuyển vào Tab 0 (Trang chủ):
    // Tự động làm mới ngầm Phiên học hôm nay để lưu và phản ánh vị trí đọc mới nhất
    if (prevIndex == 2 || newIndex == 0) {
      homeScreenKey.currentState?.refreshDashboard();
    }
    if (newIndex == 2) {
      // Khi học viên bấm vào Tab 2 (Tài liệu): tự động làm mới ngầm dữ liệu danh sách môn học mới nhất
      documentListKey.currentState?.refresh(silent: true);
    }
    if (newIndex == 4 || prevIndex == 3) {
      // Khi chuyển sang Tab 4 (Cá nhân) hoặc rời Tab 3 (Luyện tập): cập nhật biểu đồ điểm số
      profileScreenKey.currentState?.refreshStatistics();
    }
  }

  /// Khi học viên bấm "Vào học" hoặc "Tiếp tục học" từ Trang chủ:
  /// Chuyển sang luồng Tài liệu (Tab 2 - Môn học), sau đó mở Trang bài học (SubjectDetailScreen)
  /// để khi thoát PDF -> sẽ ra đúng Trang bài học, và khi thoát Bài học -> sẽ ra đúng Trang môn học!
  void _openTodaySessionInDocumentTab(TodaySessionModel session) {
    // 1. Chuyển sang Tab 2 (Tài liệu / Danh sách môn học)
    _switchToTab(2);

    // 2. Mở SubjectDetailScreen lên trên màn hình Môn học
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SubjectDetailScreen(
          subjectId: session.subjectId,
          subjectName: session.subjectName,
          initialOpenLessonId: session.lessonId,
          initialOpenPdfUrl: session.pdfUrl,
          initialOpenTitle: LessonTitleHelper.format(session.lessonNo, session.lessonTitle),
          initialOpenLastPosition: session.lastPosition,
          initialOpenReadingSeconds: session.readingSeconds,
          initialOpenIsRead: session.status == 'COMPLETED' || session.progressPercent >= 100.0,
        ),
      ),
    ).then((_) {
      // Khi học viên bấm nút "<--" trên SubjectDetailScreen để quay về DocumentListScreen (Môn học):
      // Tự động làm mới ngầm cả Trang chủ và Danh sách tài liệu
      homeScreenKey.currentState?.refreshDashboard();
      documentListKey.currentState?.refresh(silent: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // PageView cho phép vuốt giữ (drag & hold) hiển thị đồng thời 2 màn hình song song theo thời gian thực (giống Facebook)
      // pageSnapping: false -> Bắt buộc để Flutter không bọc PageScrollPhysics mặc định đè lên CustomTabScrollPhysics
      body: PageView(
        pageSnapping: false,
        controller: pageController,
        onPageChanged: _onPageChanged,
        physics: const CustomTabScrollPhysics(parent: ClampingScrollPhysics()),
        allowImplicitScrolling: true,
        scrollCacheExtent: const ScrollCacheExtent.viewport(4.0),
        children: _screens,
      ),

      // Thanh điều hướng đáy tái sử dụng kèm thanh gạch chân (indicator) trượt theo ngón tay theo thời gian thực
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: _currentIndex,
        onTabSelected: _switchToTab,
        pageController: pageController,
      ),
    );
  }
}

/// =========================================================================================
/// [BỘ ĐIỀU CHỈNH VUỐT TAB - PHONG CÁCH PONYTAIL SENIOR]:
/// - Giữ nguyên cử chỉ vuốt kéo mượt mà theo thời gian thực (realtime indicator).
/// - Triệt tiêu quán tính phóng vọt: Dù vuốt mạnh hay nhẹ đều CHỈ chuyển sang tab kề bên (±1 tab).
/// - Không can thiệp vào các cú click tab Bottom Bar -> Chuyển tab lập tức, 100% không bị giật lại!
/// =========================================================================================
class CustomTabScrollPhysics extends ScrollPhysics {
  /// 1. TỐC ĐỘ VUỐT NHANH TỐI THIỂU (pixels/giây):
  /// - Khi quẹt tay nhanh (vận tốc > minFlingVelocity), kích hoạt đổi tab ngay
  @override
  final double minFlingVelocity;

  /// 2. ĐỘ DÀI QUÃNG ĐƯỜNG KÉO TỐI THIỂU (0.4 = 40% màn hình):
  /// - Khi kéo chậm thả tay: kéo qua 40% màn hình thì sang tab mới, dưới 40% tự động đàn hồi về tab cũ
  final double dragDistanceThreshold;

  const CustomTabScrollPhysics({
    super.parent,
    this.minFlingVelocity = 1000.0,
    this.dragDistanceThreshold = 0.4
    ,
  });

  @override
  CustomTabScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return CustomTabScrollPhysics(
      parent: buildParent(ancestor),
      minFlingVelocity: minFlingVelocity,
      dragDistanceThreshold: dragDistanceThreshold,
    );
  }

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    // Nếu đang ở ngoài biên (trước tab 0 hoặc sau tab cuối)
    if ((velocity <= 0.0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0.0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }

    final double pageWidth = position.viewportDimension;
    if (pageWidth == 0.0) return null;

    final double currentPage = position.pixels / pageWidth;
    final int basePage = currentPage.floor();
    final double fraction = currentPage - basePage;

    // 1. KHÓA CHẶT ĐÍCH ĐẾN: Điểm dừng CHỈ CÓ THỂ là basePage hoặc basePage + 1
    int targetPage;
    if (velocity > minFlingVelocity) {
      // Vuốt nhanh/mạnh sang trái -> sang tab kế tiếp
      targetPage = basePage + 1;
    } else if (velocity < -minFlingVelocity) {
      // Vuốt nhanh/mạnh sang phải -> lùi về tab trước (chính là basePage)
      targetPage = basePage;
    } else {
      // Kéo chậm thả tay -> kiểm tra theo tỉ lệ quãng đường kéo (threshold 40%)
      targetPage = (fraction >= dragDistanceThreshold) ? basePage + 1 : basePage;
    }

    // Đảm bảo không vượt quá biên số trang
    final int maxPage = (position.maxScrollExtent / pageWidth).round();
    targetPage = targetPage.clamp(0, maxPage);

    final double targetPixels = targetPage * pageWidth;
    if (targetPixels == position.pixels) return null;

    // 2. [BÍ QUYẾT PONYTAIL]: Truyền velocity = 0.0
    // Triệt tiêu hoàn toàn lực quán tính phóng vọt (overshoot).
    // Lò xo ScrollSpringSimulation sẽ tự động trượt mượt mà về đúng tab kế bên,
    // TUYỆT ĐỐI không bao giờ văng sang tab thứ 3, 4 hay tab cuối!
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      targetPixels,
      0.0,
      tolerance: toleranceFor(position),
    );
  }
}
