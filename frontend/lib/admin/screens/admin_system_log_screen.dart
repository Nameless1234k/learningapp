import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../controllers/admin_system_log_controller.dart';
import '../models/system_log_model.dart';
import '../widgets/admin_hover_button.dart';
import '../widgets/admin_responsive_toolbar.dart';
import '../widgets/admin_role_badge.dart';
import '../widgets/admin_search_bar.dart';

class AdminSystemLogScreen extends StatefulWidget {
  final AdminSystemLogController? controller;
  final bool autoLoad;

  const AdminSystemLogScreen({
    super.key,
    this.controller,
    this.autoLoad = true,
  });

  @override
  State<AdminSystemLogScreen> createState() => _AdminSystemLogScreenState();
}

class _AdminSystemLogScreenState extends State<AdminSystemLogScreen> {
  late final AdminSystemLogController _controller;
  late final bool _ownsController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AdminSystemLogController();
    _scrollController.addListener(_onScroll);
    if (widget.autoLoad) {
      _controller.loadInitial();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 160) {
      _controller.loadMore();
    }
  }

  void _showLogDetail(SystemLogModel log) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Chi tiết nhật ký hệ thống',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E2238)),
                        ),
                      ),
                      _buildStatusBadge(log.status),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _detailRow('Thời gian', log.createdAt),
                  _detailRow('Người thực hiện', '${log.actorName ?? 'Hệ thống'} (${log.actorEmail ?? '—'})'),
                  _detailRow('Vai trò', _roleLabel(log.actorRole)),
                  _detailRow('Phân hệ / Hành động', '${log.module} / ${log.action}'),
                  _detailRow('Đối tượng', log.targetLabel ?? log.targetId ?? '—'),
                  _detailRow('Mô tả', log.description),
                  _detailRow('Địa chỉ IP', log.ipAddress ?? '—'),
                  if (log.metadata != null && log.metadata!.trim().isNotEmpty)
                    _detailRow('Dữ liệu bổ sung', log.metadata!),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E2238),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Đóng'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 13.5),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Color(0xFF1E2238), fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }

  String _roleLabel(String? role) =>
      AdminRoleBadge.labelFor(role, userLabel: 'Học viên');

  Widget _buildStatusBadge(String status) {
    final isFailed = status.trim().toUpperCase() == 'FAILED';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isFailed ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        isFailed ? 'Thất bại' : 'Thành công',
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: isFailed ? const Color(0xFFDC2626) : const Color(0xFF15803D),
        ),
      ),
    );
  }

  Widget _buildActionBadge(String module, String action) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Text(
        '$module · $action',
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1D4ED8),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final isCompact = MediaQuery.sizeOf(context).width < 900;
        final filters = _controller.filters;

        return Container(
          color: const Color(0xFFF3F4F6),
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 16 : 40,
            vertical: isCompact ? 20 : 32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdminPageHeader(
                title: 'Lịch sử hệ thống',
                subtitle: 'Theo dõi hoạt động đăng nhập, quản lý tài khoản và học liệu toàn hệ thống',
                countLabel: '${_controller.totalElements} bản ghi',
              ),
              const SizedBox(height: 20),

              // Thanh tìm kiếm + các bộ lọc đa chiều + nút làm mới / đặt lại
              LayoutBuilder(
                builder: (context, constraints) {
                  final searchW = math.min(340.0, constraints.maxWidth);
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: searchW,
                        child: AdminSearchBar(
                          controller: _searchController,
                          hintText: 'Tìm theo email, tên, mô tả...',
                          onSearch: (kw) => _controller.loadLogs(keyword: kw, targetPage: 0),
                          onClear: () => _controller.loadLogs(keyword: '', targetPage: 0),
                        ),
                      ),
                      AdminFilterDropdown<String>(
                        value: filters.modules.any((m) => m.value == _controller.selectedModule)
                            ? _controller.selectedModule
                            : 'ALL',
                        items: filters.modules
                            .map((m) => DropdownMenuItem(value: m.value, child: Text(m.label)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) _controller.setModuleFilter(val);
                        },
                      ),
                      AdminFilterDropdown<String>(
                        value: filters.actions.any((a) => a.value == _controller.selectedAction)
                            ? _controller.selectedAction
                            : 'ALL',
                        items: filters.actions
                            .map((a) => DropdownMenuItem(value: a.value, child: Text(a.label)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) _controller.setActionFilter(val);
                        },
                      ),
                      AdminFilterDropdown<String>(
                        value: filters.roles.any((r) => r.value == _controller.selectedRole)
                            ? _controller.selectedRole
                            : 'ALL',
                        items: filters.roles
                            .map((r) => DropdownMenuItem(value: r.value, child: Text(r.label)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) _controller.setRoleFilter(val);
                        },
                      ),
                      AdminFilterDropdown<String>(
                        value: filters.statuses.any((s) => s.value == _controller.selectedStatus)
                            ? _controller.selectedStatus
                            : 'ALL',
                        items: filters.statuses
                            .map((s) => DropdownMenuItem(value: s.value, child: Text(s.label)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) _controller.setStatusFilter(val);
                        },
                      ),
                      AdminHoverButton(
                        onTap: () {
                          _searchController.clear();
                          _controller.resetFilters();
                        },
                        icon: Icons.refresh_outlined,
                        label: 'Làm mới',
                        textColor: const Color(0xFF1E2238),
                        backgroundColor: Colors.white,
                        hoverBackgroundColor: const Color(0xFFF1F5F9),
                        borderColor: const Color(0xFFCBD5E1),
                        hoverBorderColor: const Color(0xFF94A3B8),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),

              // Bảng danh sách log
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                  ),
                  child: _controller.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _controller.errorMessage != null
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(_controller.errorMessage!, style: const TextStyle(color: Colors.red)),
                                  const SizedBox(height: 12),
                                  ElevatedButton(
                                    onPressed: () => _controller.loadLogs(targetPage: _controller.page),
                                    child: const Text('Thử lại'),
                                  ),
                                ],
                              ),
                            )
                          : _controller.logs.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Chưa có bản ghi lịch sử nào phù hợp.',
                                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 16),
                                  ),
                                )
                              : Column(
                                  children: [
                                    Expanded(
                                      child: AdminHorizontalScrollTable(
                                        minWidth: 860,
                                        child: Column(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
                                              decoration: const BoxDecoration(
                                                border: Border(bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
                                              ),
                                              child: const Row(
                                                children: [
                                                  Expanded(flex: 2, child: Text('Thời gian', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 13.5))),
                                                  Expanded(flex: 3, child: Text('Người thực hiện', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 13.5))),
                                                  Expanded(flex: 2, child: Text('Phân hệ / Hành động', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 13.5))),
                                                  Expanded(flex: 4, child: Text('Chi tiết hoạt động', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 13.5))),
                                                  Expanded(flex: 2, child: Text('Trạng thái', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B), fontSize: 13.5))),
                                                ],
                                              ),
                                            ),
                                            Expanded(
                                              child: ListView.separated(
                                                controller: _scrollController,
                                                itemCount: _controller.logs.length + (_controller.isLoadingMore ? 1 : 0),
                                                separatorBuilder: (_, _) => const Divider(color: Color(0xFFE2E8F0), height: 1),
                                                itemBuilder: (context, index) {
                                                  if (index >= _controller.logs.length) {
                                                    return const Padding(
                                                      padding: EdgeInsets.symmetric(vertical: 16),
                                                      child: Center(
                                                        child: SizedBox(
                                                          width: 22,
                                                          height: 22,
                                                          child: CircularProgressIndicator(strokeWidth: 2.5),
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                  final log = _controller.logs[index];
                                                  return Material(
                                                    color: Colors.white,
                                                    child: InkWell(
                                                      hoverColor: const Color(0xFFF8FAFC),
                                                      onTap: () => _showLogDetail(log),
                                                      child: Padding(
                                                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
                                                        child: Row(
                                                          children: [
                                                            Expanded(
                                                              flex: 2,
                                                              child: Text(
                                                                log.createdAt,
                                                                style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                                                              ),
                                                            ),
                                                            Expanded(
                                                              flex: 3,
                                                              child: Column(
                                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                                children: [
                                                                  Text(
                                                                    '${log.actorName ?? 'Hệ thống'} · ${_roleLabel(log.actorRole)}',
                                                                    overflow: TextOverflow.ellipsis,
                                                                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF1E2238)),
                                                                  ),
                                                                  if (log.actorEmail != null && log.actorEmail!.isNotEmpty)
                                                                    Text(
                                                                      log.actorEmail!,
                                                                      overflow: TextOverflow.ellipsis,
                                                                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                                                                    ),
                                                                ],
                                                              ),
                                                            ),
                                                            Expanded(
                                                              flex: 2,
                                                              child: Align(
                                                                alignment: Alignment.centerLeft,
                                                                child: _buildActionBadge(log.module, log.action),
                                                              ),
                                                            ),
                                                            Expanded(
                                                              flex: 4,
                                                              child: Text(
                                                                log.description,
                                                                maxLines: 2,
                                                                overflow: TextOverflow.ellipsis,
                                                                style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155)),
                                                              ),
                                                            ),
                                                            Expanded(
                                                              flex: 2,
                                                              child: Align(
                                                                alignment: Alignment.centerLeft,
                                                                child: _buildStatusBadge(log.status),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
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
            ],
          ),
        );
      },
    );
  }
}
