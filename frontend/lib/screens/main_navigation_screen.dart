import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../models/home_dashboard_model.dart';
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
      const PracticeScreen(),
      // Tab 4: Cá nhân
      const ProfileScreen(),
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
          initialOpenTitle: 'Bài ${session.lessonNo}. ${session.lessonTitle}',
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
      // Sử dụng CustomTabScrollPhysics: Dễ dàng tùy chỉnh tốc độ vuốt nhanh (minFlingVelocity) và độ dài quãng đường lướt (dragDistanceThreshold)
      body: PageView(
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
/// [BỘ ĐIỀU CHỈNH ĐỘ NHẠY LƯỚT / VUỐT GIỮA CÁC TAB]:
/// Tùy chỉnh trực tiếp 2 thông số này để thay đổi độ dài và tốc độ vuốt tab theo ý bạn:
/// =========================================================================================
class CustomTabScrollPhysics extends ScrollPhysics {
  /// 1. TỐC ĐỘ VUỐT NHANH TỐI THIỂU (pixels/giây):
  /// - Tăng số này lên (ví dụ: 800, 1000, 1200) -> Phải quẹt tay thật nhanh mới chuyển tab.
  /// - Mặc định trước đây của Flutter rất thấp (~100), nên chỉ cần quẹt nhẹ là nhảy.
  final double minFlingVelocity;

  /// 2. ĐỘ DÀI QUÃNG ĐƯỜNG KÉO TỐI THIỂU (tỉ lệ từ 0.0 đến 1.0, tương ứng 0% đến 100% màn hình):
  /// - Mặc định 0.45 (tức 45% màn hình): Bạn phải kéo qua 45% chiều rộng màn hình thì thả tay mới sang tab mới;
  ///   nếu kéo dưới 45% mà thả tay ra thì sẽ tự động đàn hồi (spring back) trở lại tab cũ!
  /// - Muốn phải kéo thật dài mới sang: tăng lên 0.50 (50%) hoặc 0.60 (60%).
  final double dragDistanceThreshold;

  const CustomTabScrollPhysics({
    super.parent,
    this.minFlingVelocity = 1000.0,        // <-- [TÙY CHỈNH 1]: Tốc độ vuốt nhanh (pixels/s)
    this.dragDistanceThreshold = 0.35,   // <-- [TÙY CHỈNH 2]: Độ dài quãng đường kéo (45% màn hình)
  });

  @override
  CustomTabScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return CustomTabScrollPhysics(
      parent: buildParent(ancestor),
      minFlingVelocity: minFlingVelocity,
      dragDistanceThreshold: dragDistanceThreshold,
    );
  }

  double _getPage(ScrollMetrics position) {
    return position.pixels / position.viewportDimension;
  }

  double _getPixels(ScrollMetrics position, double page) {
    return page * position.viewportDimension;
  }

  double _getTargetPixels(ScrollMetrics position, Tolerance tolerance, double velocity) {
    final double currentPage = _getPage(position);
    final int basePage = currentPage.floor();
    final double fraction = currentPage - basePage;

    // A. Nếu người dùng vuốt nhanh (Fling): yêu cầu vận tốc lớn hơn minFlingVelocity VÀ đã kéo tối thiểu 15%
    if (velocity < -minFlingVelocity && fraction < (1.0 - 0.15)) {
      return _getPixels(position, (basePage + 1).toDouble());
    } else if (velocity > minFlingVelocity && fraction > 0.15) {
      return _getPixels(position, basePage.toDouble());
    }

    // B. Nếu kéo giữ rồi thả tay: Kiểm tra ranh giới quãng đường kéo (dragDistanceThreshold)
    if (fraction >= dragDistanceThreshold) {
      return _getPixels(position, (basePage + 1).toDouble());
    } else {
      return _getPixels(position, basePage.toDouble());
    }
  }

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if ((velocity <= 0.0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0.0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final Tolerance tolerance = toleranceFor(position);
    final double target = _getTargetPixels(position, tolerance, velocity);
    if (target != position.pixels) {
      return ScrollSpringSimulation(
        spring,
        position.pixels,
        target,
        velocity,
        tolerance: tolerance,
      );
    }
    return null;
  }
}
