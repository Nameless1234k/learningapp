import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../controllers/ai_lookup_controller.dart';
import '../models/chat_lookup_model.dart';
import '../utils/app_toast.dart';
import '../utils/url_helper.dart';
import '../widgets/app_refresh_indicator.dart';
import '../widgets/notification_bell_icon.dart';
import 'pdf_viewer_screen.dart';

// =========================================================================================
// [TÊN FILE: search_screen.dart]
// [VỊ TRÍ]: lib/screens/search_screen.dart
// [MÔ HÌNH KIẾN TRÚC]: MVC (View):
// - Giao diện Tab "Tra cứu - Hỏi đáp có trích dẫn" giữ nguyên bố cục 3 màn hình mẫu.
// - Hiệu ứng Thinking... kiểu Claude tối giản (sparkle pulse + shimmer + wave dots).
// - Hiệu ứng hiển thị chữ chạy dần dần (typewriter reveal) trong thẻ câu trả lời,
//   sau khi chạy xong mới hiện phần Trích dẫn và Mở giáo trình.
// =========================================================================================

class SearchScreen extends StatefulWidget {
  final AiLookupController? controller;

  const SearchScreen({super.key, this.controller});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with AutomaticKeepAliveClientMixin {
  late final AiLookupController _controller;
  late final bool _ownsController;
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AiLookupController();
    _controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    setState(() {});
    _scrollToBottom();
  }

  void _scrollToBottom({bool immediate = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      if (immediate) {
        _scrollController.jumpTo(maxExtent);
      } else {
        _scrollController.animateTo(
          maxExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _submitQuestion([String? preset]) {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty || _controller.isLoading) return;
    if (preset == null) {
      _inputController.clear();
    }
    FocusScope.of(context).unfocus();
    _controller.sendQuestion(text);
  }

  void _openCitationPdf(ChatCitationModel citation) {
    final path = citation.filePath?.trim();
    if (path == null || path.isEmpty) {
      AppToast.error(
        context,
        'Chưa có file giáo trình tương ứng cho "${citation.title}".',
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PdfViewerScreen(
          title: citation.lessonTitle?.isNotEmpty == true
              ? citation.lessonTitle!
              : citation.title,
          pdfUrl: UrlHelper.getFullPdfUrl(path),
          lessonId: citation.lessonId,
          initialLastPosition: citation.page > 0 ? citation.page : 1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFFDFCF9);
    final primaryNavy = isDark ? const Color(0xFF1E293B) : const Color(0xFF15193B);
    final textPrimary = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF15193B);
    final textSecondary = isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE5E3DC);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            // 1. HEADER: "Tra cứu / Hỏi đáp có trích dẫn" + chuông thông báo
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, top: 14, bottom: 12),
              child: SizedBox(
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Tra cứu',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Hỏi đáp có trích dẫn',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const NotificationBellIcon(size: 42),
                  ],
                ),
              ),
            ),
            Divider(height: 1, thickness: 1, color: borderColor),

            // 2. NỘI DUNG CHÍNH: Màn hình chờ gợi ý HOẶC danh sách hội thoại (bọc AppRefreshIndicator)
            Expanded(
              child: AppRefreshIndicator(
                onRefresh: () async {
                  await Future.delayed(const Duration(milliseconds: 250));
                },
                child: _controller.messages.isEmpty
                    ? _buildEmptyState(
                        isDark: isDark,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        borderColor: borderColor,
                      )
                    : _buildChatList(
                        isDark: isDark,
                        primaryNavy: primaryNavy,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        borderColor: borderColor,
                      ),
              ),
            ),

            // 3. THANH NHẬP CÂU HỎI Ở ĐÁY
            _buildInputBar(
              isDark: isDark,
              primaryNavy: primaryNavy,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              borderColor: borderColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required Color borderColor,
  }) {
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;

    return SingleChildScrollView(
      physics: AppRefreshIndicator.alwaysScrollPhysics,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const Icon(
            Icons.auto_awesome_outlined,
            size: 32,
            color: Color(0xFFD9B22B),
          ),
          const SizedBox(height: 14),
          Text(
            'Hỏi bất cứ điều gì về lý luận',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: textPrimary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Mọi câu trả lời đều kèm trích dẫn chương và số trang trong giáo trình của bạn.',
            style: TextStyle(
              fontSize: 14,
              color: textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 24),
          ...AiLookupController.suggestedQuestions.map(
            (suggestion) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: () => _submitQuestion(suggestion),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: borderColor, width: 1.2),
                  ),
                  child: Text(
                    suggestion,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatList({
    required bool isDark,
    required Color primaryNavy,
    required Color textPrimary,
    required Color textSecondary,
    required Color borderColor,
  }) {
    final itemCount = _controller.messages.length + (_controller.isLoading ? 1 : 0);

    return ListView.builder(
      controller: _scrollController,
      physics: AppRefreshIndicator.alwaysScrollPhysics,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index == _controller.messages.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 16, left: 2),
            child: _ClaudeThinkingIndicator(
              isDark: isDark,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
            ),
          );
        }

        final msg = _controller.messages[index];
        if (msg.isUser) {
          return _buildUserBubble(msg.text, primaryNavy);
        }

        return _StreamingAnswerCard(
          key: ValueKey(msg.id),
          msg: msg,
          isDark: isDark,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          borderColor: borderColor,
          onTapCitation: _openCitationPdf,
          onProgressTick: () => _scrollToBottom(immediate: true),
          onRevealCompleted: _controller.markRevealCompleted,
        );
      },
    );
  }

  Widget _buildUserBubble(String text, Color bubbleColor) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 18, left: 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _buildInputBar({
    required bool isDark,
    required Color primaryNavy,
    required Color textPrimary,
    required Color textSecondary,
    required Color borderColor,
  }) {
    final pillBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final barBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFFDFCF9);

    return Container(
      decoration: BoxDecoration(
        color: barBg,
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Container(
        decoration: BoxDecoration(
          color: pillBg,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        padding: const EdgeInsets.only(left: 18, right: 6, top: 4, bottom: 4),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _inputController,
                enabled: !_controller.isLoading,
                textInputAction: TextInputAction.send,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submitQuestion(),
                style: TextStyle(fontSize: 14.5, color: textPrimary),
                decoration: InputDecoration(
                  hintText: 'Nhập câu hỏi về lý luận chính trị...',
                  hintStyle: TextStyle(fontSize: 14, color: textSecondary),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _inputController,
              builder: (context, value, _) {
                final canSend = value.text.trim().isNotEmpty && !_controller.isLoading;
                return InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: canSend ? () => _submitQuestion() : null,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: canSend
                          ? (isDark ? const Color(0xFF38BDF8) : primaryNavy)
                          : (isDark ? const Color(0xFF334155) : const Color(0xFF15193B)),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_upward_rounded,
                      color: isDark && canSend ? const Color(0xFF0F172A) : Colors.white,
                      size: 20,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Thẻ câu trả lời AI giữ nguyên giao diện cũ kèm hiệu ứng chạy chữ dần dần
class _StreamingAnswerCard extends StatefulWidget {
  final ChatMessageModel msg;
  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderColor;
  final void Function(ChatCitationModel citation) onTapCitation;
  final VoidCallback onProgressTick;
  final void Function(String messageId) onRevealCompleted;

  const _StreamingAnswerCard({
    super.key,
    required this.msg,
    required this.isDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderColor,
    required this.onTapCitation,
    required this.onProgressTick,
    required this.onRevealCompleted,
  });

  @override
  State<_StreamingAnswerCard> createState() => _StreamingAnswerCardState();
}

class _StreamingAnswerCardState extends State<_StreamingAnswerCard>
    with SingleTickerProviderStateMixin {
  AnimationController? _revealController;
  late List<String> _chars;
  late int _visibleCount;
  bool _isRevealing = false;
  int _ticksSinceScroll = 0;

  @override
  void initState() {
    super.initState();
    _chars = widget.msg.text.characters.toList();
    if (widget.msg.animateReveal && _chars.isNotEmpty) {
      _visibleCount = 0;
      _isRevealing = true;
      _startStreaming();
    } else {
      _visibleCount = _chars.length;
      _isRevealing = false;
    }
  }

  @override
  void didUpdateWidget(covariant _StreamingAnswerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.msg.text != widget.msg.text) {
      _revealController?.dispose();
      _revealController = null;
      _chars = widget.msg.text.characters.toList();
      _visibleCount = widget.msg.animateReveal ? 0 : _chars.length;
      _isRevealing = widget.msg.animateReveal && _chars.isNotEmpty;
      if (_isRevealing) {
        _startStreaming();
      }
    }
  }

  void _startStreaming() {
    final total = _chars.length;
    final durationMs = (total * 14).clamp(800, 2600);
    final controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: durationMs),
    );
    _revealController = controller;

    controller.addListener(() {
      if (!mounted) return;
      final nextCount = (controller.value * total).floor().clamp(0, total);
      if (nextCount == _visibleCount) return;

      setState(() {
        _visibleCount = nextCount;
      });

      _ticksSinceScroll++;
      if (_ticksSinceScroll >= 6) {
        _ticksSinceScroll = 0;
        widget.onProgressTick();
      }
    });

    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _visibleCount = total;
          _isRevealing = false;
        });
        widget.onProgressTick();
        widget.onRevealCompleted(widget.msg.id);
      }
    });

    controller.forward();
  }

  @override
  void dispose() {
    _revealController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardBg = widget.isDark ? const Color(0xFF1E293B) : Colors.white;
    final openTarget = widget.msg.primaryDocument ??
        (widget.msg.citations.isNotEmpty ? widget.msg.citations.first : null);

    final displayedText = _isRevealing
        ? _chars.take(_visibleCount).join()
        : widget.msg.text;

    final showCitations = !_isRevealing && widget.msg.citations.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: widget.msg.isError
              ? const Color(0xFFEF4444).withValues(alpha: 0.45)
              : widget.borderColor,
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            displayedText,
            style: TextStyle(
              fontSize: 14.5,
              color: widget.msg.isError
                  ? (widget.isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C))
                  : widget.textPrimary,
              height: 1.55,
            ),
          ),
          if (showCitations) ...[
            const SizedBox(height: 16),
            Divider(height: 1, thickness: 1, color: widget.borderColor),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  Icons.format_quote_rounded,
                  size: 18,
                  color: widget.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Trích dẫn',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: widget.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...widget.msg.citations.map(
              (citation) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => widget.onTapCitation(citation),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          size: 16,
                          color: widget.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: citation.title,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: widget.textPrimary,
                                  ),
                                ),
                                TextSpan(
                                  text: '  ${citation.lessonLabel}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: widget.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (openTarget != null) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => widget.onTapCitation(openTarget),
                child: Text(
                  'Mở giáo trình',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: widget.textPrimary,
                    decoration: TextDecoration.underline,
                    decorationColor: widget.textPrimary,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Hiệu ứng chờ kiểu Claude tối giản: icon sao nhịp xoay + chữ "Thinking" lướt sáng + 3 chấm sóng mượt
class _ClaudeThinkingIndicator extends StatefulWidget {
  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;

  const _ClaudeThinkingIndicator({
    required this.isDark,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  State<_ClaudeThinkingIndicator> createState() => _ClaudeThinkingIndicatorState();
}

class _ClaudeThinkingIndicatorState extends State<_ClaudeThinkingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sparkleColor = widget.isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final dotBaseColor = widget.isDark ? const Color(0xFF94A3B8) : const Color(0xFF15193B);

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final t = _anim.value;
        final angle = math.sin(t * 2 * math.pi) * 0.22;
        final scale = 0.92 + 0.14 * (0.5 + 0.5 * math.sin(t * 2 * math.pi));
        final shimmerPos = (t * 2.4) - 0.7;

        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Transform.rotate(
              angle: angle,
              child: Transform.scale(
                scale: scale,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: sparkleColor,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) {
                return LinearGradient(
                  begin: Alignment(-1.0 + shimmerPos, 0),
                  end: Alignment(0.2 + shimmerPos, 0),
                  colors: [
                    widget.textSecondary,
                    widget.textPrimary,
                    widget.textSecondary,
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ).createShader(bounds);
              },
              child: const Text(
                'Thinking',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            const SizedBox(width: 4),
            for (int i = 0; i < 3; i++)
              Builder(
                builder: (context) {
                  final wave = math.sin((t * 2 * math.pi) - (i * 0.85));
                  final dy = -3.2 * math.max(0.0, wave);
                  final alpha = 0.32 + 0.68 * ((wave + 1.0) / 2.0);
                  return Transform.translate(
                    offset: Offset(0, dy),
                    child: Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.only(right: 3.5, top: 3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dotBaseColor.withValues(alpha: alpha),
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
