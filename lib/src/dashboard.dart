import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'data.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.controller});

  final ReservationController controller;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Timer _clockTimer;
  DateTime _now = DateTime.now();
  late String _todayKey;
  bool _settingsOpen = false;
  bool _sidebarOpen = true;

  @override
  void initState() {
    super.initState();
    _todayKey = dateKey(_now);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      final nextNow = DateTime.now();
      final nextTodayKey = dateKey(nextNow);
      if (nextTodayKey != _todayKey) {
        _todayKey = nextTodayKey;
        unawaited(widget.controller.handleDayRollover());
      }
      setState(() {
        _now = nextNow;
      });
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  Future<void> _saveSettings(AppSettings settings) async {
    await widget.controller.updateSettings(settings, refreshAfterSave: true);
    if (!mounted) {
      return;
    }
    setState(() {
      _settingsOpen = false;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('配置已保存并生效')));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final scale = DashboardScale.fromSize(constraints.biggest);
            final controller = widget.controller;
            return Scaffold(
              body: SafeArea(
                child: Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.all(scale.pagePadding),
                      child: Column(
                        children: [
                          _DashboardHeader(
                            controller: controller,
                            now: _now,
                            scale: scale,
                          ),
                          SizedBox(height: scale.gap),
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _TimelineStage(
                                    controller: controller,
                                    now: _now,
                                    scale: scale,
                                  ),
                                ),
                                SizedBox(width: scale.gap * 0.8),
                                _SidebarToggle(
                                  scale: scale,
                                  open: _sidebarOpen,
                                  onTap: () {
                                    setState(() {
                                      _sidebarOpen = !_sidebarOpen;
                                    });
                                  },
                                ),
                                SizedBox(width: scale.gap * 0.8),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  width: _sidebarOpen ? scale.sidebarWidth : 0,
                                  child: _sidebarOpen
                                      ? _SummarySidebar(
                                          controller: controller,
                                          scale: scale,
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: scale.gap),
                          _FooterBar(controller: controller, scale: scale),
                          SizedBox(height: scale.gap),
                          _BottomToolbar(
                            controller: controller,
                            scale: scale,
                            onOpenSettings: () {
                              setState(() {
                                _settingsOpen = true;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    if (_settingsOpen)
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () {
                            setState(() {
                              _settingsOpen = false;
                            });
                          },
                          child: Container(
                            color: Colors.black.withValues(alpha: 0.06),
                          ),
                        ),
                      ),
                    if (_settingsOpen)
                      Positioned(
                        right: scale.pagePadding,
                        bottom:
                            scale.pagePadding +
                            scale.toolbarHeight +
                            scale.footerHeight +
                            scale.gap * 2,
                        child: SettingsOverlay(
                          initialSettings: controller.settings,
                          scale: scale,
                          configFilePath: controller.configFilePath,
                          onCancel: () {
                            setState(() {
                              _settingsOpen = false;
                            });
                          },
                          onSave: _saveSettings,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class DashboardScale {
  DashboardScale._(this.size, this.factor);

  final Size size;
  final double factor;
  static const double _minCompactFactor = 0.62;

  factory DashboardScale.fromSize(Size size) {
    final widthScale = size.width / 1920;
    final heightScale = size.height / 1080;
    final factor = math
        .min(widthScale, heightScale)
        .clamp(_minCompactFactor, 1.45);
    return DashboardScale._(size, factor);
  }

  double v(double value) => value * factor;

  double dimension(
    double value, {
    double min = 0,
    double max = double.infinity,
  }) {
    final effectiveMin = min == 0
        ? 0.0
        : math.min(min, value * _minCompactFactor).toDouble();
    return (value * factor).clamp(effectiveMin, max).toDouble();
  }

  double text(double value, [double min = 0, double max = double.infinity]) {
    final effectiveMin = min == 0
        ? 0.0
        : math.min(min, value * _minCompactFactor).toDouble();
    return (value * factor).clamp(effectiveMin, max).toDouble();
  }

  double get pagePadding => dimension(18, min: 14, max: 32);
  double get gap => dimension(12, min: 10, max: 20);
  double get headerHeight => dimension(92, min: 82, max: 120);
  double get footerHeight => dimension(72, min: 64, max: 92);
  double get toolbarHeight => dimension(70, min: 62, max: 90);
  double get sidebarWidth => dimension(248, min: 210, max: 320);
  double get labelWidth => dimension(128, min: 104, max: 156);
  double get trackHeight => dimension(88, min: 72, max: 104);
  double get rulerHeight => dimension(42, min: 34, max: 56);
  double get radius => dimension(18, min: 14, max: 24);
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.controller,
    required this.now,
    required this.scale,
  });

  final ReservationController controller;
  final DateTime now;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    final status = _HeaderStatusData.fromController(controller);
    final progress = controller.refreshProgress(now);
    return Container(
      height: scale.headerHeight,
      padding: EdgeInsets.symmetric(
        horizontal: scale.v(24),
        vertical: scale.dimension(12, min: 6, max: 16),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scale.radius),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: scale.v(48),
                  height: scale.v(48),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(scale.v(14)),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3B82F6), Color(0xFF8B5CF6)],
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.calendar_month_rounded,
                    color: Colors.white,
                    size: scale.v(24),
                  ),
                ),
                SizedBox(width: scale.v(14)),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: scale.text(28, 22, 34),
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF111827),
                          height: 1,
                        ),
                        children: const [
                          TextSpan(text: '活动室'),
                          TextSpan(
                            text: '预约看板',
                            style: TextStyle(color: Color(0xFF3B82F6)),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: scale.dimension(2, min: 1, max: 2)),
                    Text(
                      controller.storeName ?? '未连接门店',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: scale.text(13, 11, 16),
                        color: const Color(0xFF6B7280),
                        fontWeight: FontWeight.w600,
                        height: 1,
                      ),
                    ),
                  ],
                ),
                SizedBox(width: scale.v(20)),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: scale.v(14),
                    vertical: scale.v(10),
                  ),
                  decoration: BoxDecoration(
                    color: status.background,
                    borderRadius: BorderRadius.circular(scale.v(12)),
                    border: Border.all(color: status.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: scale.v(10),
                        height: scale.v(10),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: status.dot,
                          boxShadow: [
                            BoxShadow(
                              color: status.dot.withValues(alpha: 0.45),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: scale.v(10)),
                      Text(
                        status.text,
                        style: TextStyle(
                          fontSize: scale.text(13, 11, 15),
                          color: status.textColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: scale.v(12)),
                      SizedBox(
                        width: scale.v(22),
                        height: scale.v(22),
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 2.4,
                          backgroundColor: status.border,
                          valueColor: AlwaysStoppedAnimation<Color>(status.dot),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: scale.v(12)),
          _TimeInfoCard(
            label: '数据更新',
            icon: Icons.sync_rounded,
            value: controller.lastUpdatedText,
            scale: scale,
            variant: _TimeCardVariant.subtle,
          ),
          SizedBox(width: scale.v(12)),
          _TimeInfoCard(
            label: '当前时间',
            icon: Icons.schedule_rounded,
            value: formatClock(now, showSeconds: true),
            scale: scale,
            variant: _TimeCardVariant.highlight,
          ),
        ],
      ),
    );
  }
}

class _TimeInfoCard extends StatelessWidget {
  const _TimeInfoCard({
    required this.label,
    required this.icon,
    required this.value,
    required this.scale,
    required this.variant,
  });

  final String label;
  final IconData icon;
  final String value;
  final DashboardScale scale;
  final _TimeCardVariant variant;

  @override
  Widget build(BuildContext context) {
    final isHighlight = variant == _TimeCardVariant.highlight;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: scale.v(14),
        vertical: scale.v(8),
      ),
      decoration: BoxDecoration(
        color: isHighlight ? null : const Color(0xFFF5F6F8),
        gradient: isHighlight
            ? const LinearGradient(
                colors: [Color(0xFF3B82F6), Color(0xFF8B5CF6)],
              )
            : null,
        borderRadius: BorderRadius.circular(scale.v(12)),
        border: Border.all(
          color: isHighlight
              ? const Color(0xFFBFDBFE)
              : const Color(0xFFE5E7EB),
        ),
        boxShadow: isHighlight
            ? const [
                BoxShadow(
                  color: Color(0x223B82F6),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isHighlight ? Colors.white : const Color(0xFF9CA3AF),
            size: scale.v(18),
          ),
          SizedBox(width: scale.v(10)),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: scale.text(11, 9, 12),
                  color: isHighlight
                      ? const Color(0xFFE0E7FF)
                      : const Color(0xFF9CA3AF),
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
              SizedBox(height: scale.v(2)),
              Text(
                value,
                style: TextStyle(
                  fontSize: scale.text(18, 14, 20),
                  color: isHighlight ? Colors.white : const Color(0xFF374151),
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimelineStage extends StatelessWidget {
  const _TimelineStage({
    required this.controller,
    required this.now,
    required this.scale,
  });

  final ReservationController controller;
  final DateTime now;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    final sections = controller.currentSections;
    return Column(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF5F6F8),
              borderRadius: BorderRadius.circular(scale.radius),
            ),
            child: sections.isEmpty
                ? _StageEmptyState(controller: controller, scale: scale)
                : SingleChildScrollView(
                    padding: EdgeInsets.only(right: scale.v(6)),
                    child: Column(
                      children: [
                        for (final section in sections) ...[
                          _AreaTimelineGroup(
                            section: section,
                            selectedDate: controller.selectedDate,
                            now: now,
                            scale: scale,
                          ),
                          SizedBox(height: scale.v(14)),
                        ],
                      ],
                    ),
                  ),
          ),
        ),
        if (controller.errorMessage != null && sections.isNotEmpty) ...[
          SizedBox(height: scale.v(10)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: scale.v(16),
              vertical: scale.v(12),
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(scale.v(14)),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Text(
              controller.errorMessage!,
              style: TextStyle(
                fontSize: scale.text(13, 11, 15),
                color: const Color(0xFF92400E),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StageEmptyState extends StatelessWidget {
  const _StageEmptyState({required this.controller, required this.scale});

  final ReservationController controller;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: scale.v(84),
              height: scale.v(84),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(scale.v(24)),
              ),
              child: Icon(
                Icons.space_dashboard_outlined,
                size: scale.v(40),
                color: const Color(0xFF3B82F6),
              ),
            ),
            SizedBox(height: scale.v(20)),
            Text(
              controller.credentialsMissing ? '请先配置登录信息' : '暂无可展示数据',
              style: TextStyle(
                fontSize: scale.text(26, 20, 30),
                color: const Color(0xFF111827),
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: scale.v(10)),
            Text(
              controller.credentialsMissing
                  ? '设置会写入本地配置文件，点击保存后才会生效，账号密码将以加密形式落盘。'
                  : controller.errorMessage ?? '当前日期还未成功获取到预约数据。',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: scale.text(14, 12, 16),
                color: const Color(0xFF6B7280),
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
            SizedBox(height: scale.v(18)),
            FilledButton.icon(
              onPressed: controller.credentialsMissing
                  ? null
                  : controller.refreshCurrentSelection,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('重新加载'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AreaTimelineGroup extends StatelessWidget {
  const _AreaTimelineGroup({
    required this.section,
    required this.selectedDate,
    required this.now,
    required this.scale,
  });

  final AreaSection section;
  final DateOption selectedDate;
  final DateTime now;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    final stats = AreaStats.fromPlaces(section.places);
    final iconText = section.area.name.contains('乒') ? '乒' : '台';
    final iconBackground = section.area.name.contains('乒')
        ? const Color(0xFFECFDF5)
        : const Color(0xFFF5F3FF);
    final iconBorder = section.area.name.contains('乒')
        ? const Color(0xFFA7F3D0)
        : const Color(0xFFDDD6FE);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: scale.v(8),
            vertical: scale.v(4),
          ),
          child: Row(
            children: [
              Container(
                width: scale.v(40),
                height: scale.v(40),
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(scale.v(14)),
                  border: Border.all(color: iconBorder),
                ),
                alignment: Alignment.center,
                child: Text(
                  iconText,
                  style: TextStyle(
                    fontSize: scale.text(16, 14, 19),
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF111827),
                  ),
                ),
              ),
              SizedBox(width: scale.v(10)),
              Text(
                section.area.name,
                style: TextStyle(
                  fontSize: scale.text(22, 18, 26),
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF111827),
                ),
              ),
              SizedBox(width: scale.v(10)),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: scale.v(10),
                  vertical: scale.v(6),
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(scale.v(10)),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Text(
                  '${section.places.length} 张桌台 · ${stats.bookedSlots} 已预约 / ${stats.freeSlots} 空闲',
                  style: TextStyle(
                    fontSize: scale.text(11, 10, 13),
                    color: const Color(0xFF6B7280),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: scale.v(6)),
        _TimelineChart(
          section: section,
          selectedDate: selectedDate,
          now: now,
          scale: scale,
        ),
      ],
    );
  }
}

class _TimelineChart extends StatelessWidget {
  const _TimelineChart({
    required this.section,
    required this.selectedDate,
    required this.now,
    required this.scale,
  });

  final AreaSection section;
  final DateOption selectedDate;
  final DateTime now;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    final isToday = isSameDay(selectedDate.date, now);
    final timelineScale = TimelineScaleLayout.fromPlaces(section.places);
    final nowFraction = isToday ? timelineScale.fractionForDateTime(now) : null;
    final rulerTicks = timelineScale.rulerTickSeconds;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scale.radius),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final labelWidth = scale.labelWidth;
          final timelineWidth = math.max(
            460.0,
            constraints.maxWidth - labelWidth,
          );
          final bodyHeight = section.places.length * scale.trackHeight;
          final rulerLabelWidth = scale.v(40);
          final rulerEdgePadding = scale.v(6);
          return Column(
            children: [
              SizedBox(
                height: scale.rulerHeight,
                child: Row(
                  children: [
                    Container(
                      width: labelWidth,
                      height: double.infinity,
                      decoration: const BoxDecoration(
                        border: Border(
                          right: BorderSide(color: Color(0xFFE5E7EB)),
                          bottom: BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        color: Color(0xFFF5F6F8),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '场地 / 时间轴',
                        style: TextStyle(
                          fontSize: scale.text(11, 10, 12),
                          color: const Color(0xFF9CA3AF),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: timelineWidth,
                      height: double.infinity,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Container(color: const Color(0xFFF5F6F8)),
                          ),
                          for (final second in rulerTicks)
                            Positioned(
                              left:
                                  timelineWidth *
                                  timelineScale.fractionForSeconds(second),
                              top: 0,
                              bottom: 0,
                              child: Container(
                                width: 1,
                                color: const Color(0xFFE5E7EB),
                              ),
                            ),
                          for (final second in rulerTicks)
                            Positioned(
                              left:
                                  (timelineWidth *
                                              timelineScale.fractionForSeconds(
                                                second,
                                              ) -
                                          rulerLabelWidth / 2)
                                      .clamp(
                                        rulerEdgePadding,
                                        math.max(
                                          rulerEdgePadding,
                                          timelineWidth -
                                              rulerLabelWidth -
                                              rulerEdgePadding,
                                        ),
                                      )
                                      .toDouble(),
                              top: 0,
                              bottom: 0,
                              child: SizedBox(
                                width: rulerLabelWidth,
                                child: Center(
                                  child: Text(
                                    formatRulerSecond(second),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: scale.text(11, 10, 12),
                                      color: const Color(0xFF6B7280),
                                      fontWeight: FontWeight.w700,
                                      height: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          if (nowFraction != null)
                            Positioned(
                              left: (timelineWidth * nowFraction - scale.v(24))
                                  .clamp(
                                    rulerEdgePadding,
                                    math.max(
                                      rulerEdgePadding,
                                      timelineWidth -
                                          scale.v(48) -
                                          rulerEdgePadding,
                                    ),
                                  )
                                  .toDouble(),
                              bottom: scale.v(14),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: scale.v(6),
                                  vertical: scale.v(2),
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF3B82F6),
                                  borderRadius: BorderRadius.circular(
                                    scale.v(6),
                                  ),
                                ),
                                child: Text(
                                  formatClock(now),
                                  style: TextStyle(
                                    fontSize: scale.text(10, 9, 11),
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    height: 1,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: bodyHeight,
                child: Stack(
                  children: [
                    Column(
                      children: [
                        for (final place in section.places)
                          _VenueTrackRow(
                            place: place,
                            timelineWidth: timelineWidth,
                            labelWidth: labelWidth,
                            scale: scale,
                            now: now,
                            isToday: isToday,
                            nowFraction: nowFraction,
                            timelineScale: timelineScale,
                          ),
                      ],
                    ),
                    if (nowFraction != null)
                      Positioned(
                        left: labelWidth + timelineWidth * nowFraction,
                        top: 0,
                        bottom: 0,
                        child: _NowLine(scale: scale),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _VenueTrackRow extends StatelessWidget {
  const _VenueTrackRow({
    required this.place,
    required this.timelineWidth,
    required this.labelWidth,
    required this.scale,
    required this.now,
    required this.isToday,
    required this.nowFraction,
    required this.timelineScale,
  });

  final PlaceColumn place;
  final double timelineWidth;
  final double labelWidth;
  final DashboardScale scale;
  final DateTime now;
  final bool isToday;
  final double? nowFraction;
  final TimelineScaleLayout timelineScale;

  @override
  Widget build(BuildContext context) {
    final segments = mergeTimelineSegments(
      place.slots,
      timelineScale,
      now: now,
      isToday: isToday,
    );
    final rulerTicks = timelineScale.rulerTickSeconds;
    return Container(
      height: scale.trackHeight,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF0F1F3))),
      ),
      child: Row(
        children: [
          Container(
            width: labelWidth,
            height: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: scale.v(14)),
            decoration: const BoxDecoration(
              border: Border(right: BorderSide(color: Color(0xFFE5E7EB))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    place.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: scale.text(15, 12, 17),
                      color: const Color(0xFF111827),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: timelineWidth,
            height: double.infinity,
            child: Stack(
              children: [
                for (final second in rulerTicks)
                  Positioned(
                    left:
                        timelineWidth *
                        timelineScale.fractionForSeconds(second),
                    top: 0,
                    bottom: 0,
                    child: Container(width: 1, color: const Color(0xFFF0F1F3)),
                  ),
                for (final segment in segments)
                  Positioned(
                    left: timelineWidth * segment.startFraction,
                    top: scale.v(8),
                    bottom: scale.v(8),
                    width: math.max(
                      timelineWidth * segment.widthFraction,
                      segment.isFree ? scale.v(8) : scale.v(16),
                    ),
                    child: segment.isFree
                        ? CustomPaint(painter: FreeMarkerPainter())
                        : _TimelineSegmentBlock(
                            segment: segment,
                            scale: scale,
                            onTap: segment.order == null
                                ? null
                                : () => showDialog<void>(
                                    context: context,
                                    builder: (context) => _OrderDetailDialog(
                                      order: segment.order!,
                                    ),
                                  ),
                          ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineSegmentBlock extends StatelessWidget {
  const _TimelineSegmentBlock({
    required this.segment,
    required this.scale,
    this.onTap,
  });

  final TimelineSegment segment;
  final DashboardScale scale;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = SegmentPalette.fromSegment(segment);
    final order = segment.order;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(scale.v(10)),
      child: InkWell(
        borderRadius: BorderRadius.circular(scale.v(10)),
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final segmentWidth = constraints.maxWidth;
            final segmentHeight = constraints.maxHeight;
            final isOrderSegment = order != null;
            final compact = segmentWidth < scale.v(152);
            final tiny = segmentWidth < scale.v(80);

            return Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? scale.v(4) : scale.v(6),
                vertical: scale.v(3),
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(scale.v(10)),
                border: Border.all(color: palette.border, width: 1.2),
                color: isOrderSegment ? null : palette.background,
                gradient: isOrderSegment
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [palette.gradientStart, palette.gradientEnd],
                      )
                    : null,
                boxShadow: isOrderSegment
                    ? [
                        BoxShadow(
                          color: palette.shadowColor,
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.18),
                          blurRadius: 0,
                          spreadRadius: -2,
                          offset: const Offset(0, -1),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: palette.border.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: isOrderSegment
                  ? _buildOrderContent(
                      order,
                      palette,
                      scale,
                      segmentWidth,
                      segmentHeight,
                      compact,
                      tiny,
                      segment,
                    )
                  : _buildNonOrderContent(
                      segment,
                      palette,
                      scale,
                      segmentWidth,
                      segmentHeight,
                    ),
            );
          },
        ),
      ),
    );
  }
}

String _safeLabel(String? value, {String fallback = ''}) {
  final normalized = value?.trim() ?? '';
  return normalized.isEmpty ? fallback : normalized;
}

Widget _buildOrderContent(
  OrderInfo order,
  SegmentPalette palette,
  DashboardScale scale,
  double segmentWidth,
  double segmentHeight,
  bool compact,
  bool tiny,
  TimelineSegment segment,
) {
  final showAvatar = segmentWidth >= scale.v(28);
  final showName = !tiny;
  final showPhone = segmentWidth >= scale.v(80) && segmentHeight >= scale.v(50);
  final showTimeLine =
      segmentWidth >= scale.v(60) && segmentHeight >= scale.v(60);

  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.center,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (showAvatar) ...[
            _OrderAvatarBadge(order: order, palette: palette, scale: scale),
            SizedBox(width: scale.v(4)),
          ],
          if (showName)
            Flexible(
              child: Text(
                _safeLabel(order.userName, fallback: '已预约'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: scale.text(compact ? 10.5 : 12, 9, 13),
                  color: palette.titleColor,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ),
        ],
      ),
      if (showPhone &&
          _safeLabel(order.phone).isNotEmpty &&
          _safeLabel(order.phone) != '-') ...[
        SizedBox(height: scale.v(2)),
        Text(
          order.phone,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: scale.text(10, 9, 11),
            color: palette.subtitleColor,
            fontWeight: FontWeight.w600,
            height: 1,
          ),
        ),
      ],
      if (showTimeLine) ...[
        SizedBox(height: scale.v(2)),
        Text(
          _safeLabel(order.shortRange),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: scale.text(9, 8, 10),
            color: palette.tagText,
            fontWeight: FontWeight.w700,
            height: 1,
          ),
        ),
      ],
    ],
  );
}

Widget _buildNonOrderContent(
  TimelineSegment segment,
  SegmentPalette palette,
  DashboardScale scale,
  double segmentWidth,
  double segmentHeight,
) {
  final showTimeChip =
      segmentHeight >= scale.v(38) && segmentWidth >= scale.v(120);

  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.center,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      if (showTimeChip)
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: scale.v(6),
            vertical: scale.v(2),
          ),
          decoration: BoxDecoration(
            color: palette.tagBackground,
            borderRadius: BorderRadius.circular(scale.v(999)),
            border: Border.all(color: palette.tagBorder, width: 0.8),
          ),
          child: Text(
            segment.timeText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: scale.text(9, 8, 10),
              color: palette.tagText,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ),
    ],
  );
}

class _OrderAvatarBadge extends StatelessWidget {
  const _OrderAvatarBadge({
    required this.order,
    required this.palette,
    required this.scale,
  });

  final OrderInfo order;
  final SegmentPalette palette;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    final size = scale.v(22);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.avatarBackground,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: order.hasAvatar
          ? Image.network(
              order.safeAvatarUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _OrderAvatarFallback(
                text: _avatarFallbackText(order.userName),
                scale: scale,
              ),
            )
          : _OrderAvatarFallback(
              text: _avatarFallbackText(order.userName),
              scale: scale,
            ),
    );
  }
}

class _OrderAvatarFallback extends StatelessWidget {
  const _OrderAvatarFallback({required this.text, required this.scale});

  final String text;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: scale.text(11, 10, 12),
        color: Colors.white,
        fontWeight: FontWeight.w800,
        height: 1,
      ),
    );
  }
}

String _avatarFallbackText(String userName) {
  final trimmed = _safeLabel(userName, fallback: '?');
  if (trimmed.isEmpty || trimmed == '-') {
    return '?';
  }
  return trimmed.characters.first;
}

class _NowLine extends StatelessWidget {
  const _NowLine({required this.scale});

  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    return Container(width: scale.v(2.5), color: const Color(0xFF3B82F6));
  }
}

class _OrderDetailDialog extends StatelessWidget {
  const _OrderDetailDialog({required this.order});

  final OrderInfo order;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(order.userName),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailLine(label: '手机号', value: order.phone),
            _DetailLine(label: '预约时间', value: order.dateTime),
            _DetailLine(label: '支付方式', value: order.payTypeName),
            _DetailLine(label: '使用状态', value: order.useTime),
            _DetailLine(label: '订单号', value: order.orderId),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF6B7280),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummarySidebar extends StatelessWidget {
  const _SummarySidebar({required this.controller, required this.scale});

  final ReservationController controller;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    final areas = controller.availableAreas;
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(scale.v(16)),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(scale.radius),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 12,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  '扫码预约',
                  style: TextStyle(
                    fontSize: scale.text(18, 15, 20),
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF111827),
                  ),
                ),
                SizedBox(height: scale.v(6)),
                Text(
                  '微信扫码即可快速预约活动室',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: scale.text(12, 10, 13),
                    color: const Color(0xFF6B7280),
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: scale.v(14)),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(scale.v(18)),
                    border: Border.all(
                      color: const Color(0xFFE5E7EB),
                      width: 2,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(scale.v(16)),
                    child: Image.asset(
                      'lib/res/pic2.png',
                      width: scale.v(210),
                      height: scale.v(210),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                SizedBox(height: scale.v(14)),
              _SidebarMetricRow(
                label: '工作日',
                value: '16:45-23:45',
                tone: _BusyTone.neutral,
                scale: scale,
              ),
              _SidebarMetricRow(
                label: '节假日',
                value: '全天',
                tone: _BusyTone.neutral,
                scale: scale,
              ),
              ],
            ),
          ),
          SizedBox(height: scale.gap),
          _SidebarInfoCard(
            title: '今日概况',
            scale: scale,
            children: [
              for (final area in areas)
                _SidebarMetricRow(
                  label: area.name,
                  value: '繁忙度 ${controller.areaStats(area.id).busyPercentText}',
                  tone: _BusyTone.fromRate(
                    controller.areaStats(area.id).busyRate,
                  ),
                  scale: scale,
                ),

            ],
          ),
          SizedBox(height: scale.gap),
          _SidebarInfoCard(
            title: '快速提示',
            scale: scale,
            children: [
              _SidebarTip(text: '底部可切换全部、乒乓球、台球视图', scale: scale),
              _SidebarTip(text: '点击已预约色块可查看订单详情', scale: scale),
              _SidebarTip(text: '修改设置后点击保存才会真正生效', scale: scale),
            ],
          ),
        ],
      ),
    );
  }
}

class _SidebarInfoCard extends StatelessWidget {
  const _SidebarInfoCard({
    required this.title,
    required this.scale,
    required this.children,
  });

  final String title;
  final DashboardScale scale;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(scale.v(16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scale.radius),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: scale.text(13, 11, 14),
              color: const Color(0xFF6B7280),
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: scale.v(10)),
          ...children,
        ],
      ),
    );
  }
}

class _SidebarMetricRow extends StatelessWidget {
  const _SidebarMetricRow({
    required this.label,
    required this.value,
    required this.tone,
    required this.scale,
  });

  final String label;
  final String value;
  final _BusyTone tone;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      fontSize: scale.text(12, 10, 13),
      color: tone.labelColor,
      fontWeight: FontWeight.w700,
    );
    final valueStyle = TextStyle(
      fontSize: scale.text(12, 10, 13),
      color: tone.valueColor,
      fontWeight: FontWeight.w800,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: scale.v(8)),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: scale.v(12),
          vertical: scale.v(10),
        ),
        decoration: BoxDecoration(
          color: tone.background,
          borderRadius: BorderRadius.circular(scale.v(12)),
          border: Border.all(color: tone.border),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < scale.v(170)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ToneDot(color: tone.dotColor, scale: scale),
                      SizedBox(width: scale.v(6)),
                      Text(label, style: labelStyle),
                    ],
                  ),
                  SizedBox(height: scale.v(4)),
                  Text(
                    value,
                    style: valueStyle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              );
            }

            return Row(
              children: [
                _ToneDot(color: tone.dotColor, scale: scale),
                SizedBox(width: scale.v(8)),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: labelStyle,
                  ),
                ),
                SizedBox(width: scale.v(8)),
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: valueStyle,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SidebarTip extends StatelessWidget {
  const _SidebarTip({required this.text, required this.scale});

  final String text;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: scale.v(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: scale.v(6),
            height: scale.v(6),
            margin: EdgeInsets.only(top: scale.v(6)),
            decoration: const BoxDecoration(
              color: Color(0xFF3B82F6),
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: scale.v(8)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: scale.text(12, 10, 13),
                color: const Color(0xFF6B7280),
                fontWeight: FontWeight.w600,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarToggle extends StatelessWidget {
  const _SidebarToggle({
    required this.scale,
    required this.open,
    required this.onTap,
  });

  final DashboardScale scale;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scale.v(12)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(scale.v(12)),
          child: Container(
            width: scale.v(28),
            height: scale.v(76),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(scale.v(12)),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Icon(
              open ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
              color: const Color(0xFF6B7280),
              size: scale.v(20),
            ),
          ),
        ),
      ),
    );
  }
}

class _FooterBar extends StatelessWidget {
  const _FooterBar({required this.controller, required this.scale});

  final ReservationController controller;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: scale.footerHeight,
      padding: EdgeInsets.symmetric(horizontal: scale.v(18)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scale.radius),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Wrap(
            spacing: scale.v(18),
            runSpacing: scale.v(10),
            children: [
              _FooterMetric(
                icon: Icons.table_restaurant_rounded,
                iconBackground: const Color(0xFFEFF6FF),
                iconColor: const Color(0xFF3B82F6),
                value: controller.visiblePlacesCount.toString(),
                label: '桌台总数',
                scale: scale,
              ),
              _FooterMetric(
                icon: Icons.event_available_rounded,
                iconBackground: const Color(0xFFECFDF5),
                iconColor: const Color(0xFF10B981),
                value: controller.freeSlots.toString(),
                label: '空闲时段',
                scale: scale,
              ),
              _FooterMetric(
                icon: Icons.assignment_turned_in_rounded,
                iconBackground: const Color(0xFFFFFBEB),
                iconColor: const Color(0xFFF59E0B),
                value: controller.bookedSlots.toString(),
                label: '已预约',
                scale: scale,
              ),
              _FooterMetric(
                icon: Icons.auto_graph_rounded,
                iconBackground: const Color(0xFFF5F3FF),
                iconColor: const Color(0xFF8B5CF6),
                value: controller.totalSlots.toString(),
                label: '总时段',
                scale: scale,
              ),
            ],
          ),
          const Spacer(),
          Wrap(
            spacing: scale.v(14),
            children: [
              _LegendItem(
                color: const Color(0xFFFFEDD5),
                borderColor: const Color(0xFFFDE68A),
                label: '已预约',
                scale: scale,
              ),
              _LegendLine(label: '空闲', scale: scale),
              _LegendDot(label: '当前时刻', scale: scale),
            ],
          ),
        ],
      ),
    );
  }
}

class _FooterMetric extends StatelessWidget {
  const _FooterMetric({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.value,
    required this.label,
    required this.scale,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String value;
  final String label;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    final metricScale = 1.3;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: scale.v(34 * metricScale),
          height: scale.v(34 * metricScale),
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(scale.v(12 * metricScale)),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: iconColor, size: scale.v(18 * metricScale)),
        ),
        SizedBox(width: scale.v(8 * metricScale)),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value,
                style: TextStyle(
                  fontSize: scale.text(28, 22, 31),
                  color: iconColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextSpan(
                text: ' $label',
                style: TextStyle(
                  fontSize: scale.text(15.4, 12.6, 16.8),
                  color: const Color(0xFF9CA3AF),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _TimeCardVariant { subtle, highlight }

class _ToneDot extends StatelessWidget {
  const _ToneDot({required this.color, required this.scale});

  final Color color;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: scale.v(8),
      height: scale.v(8),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _BusyTone {
  const _BusyTone({
    required this.background,
    required this.border,
    required this.labelColor,
    required this.valueColor,
    required this.dotColor,
  });

  final Color background;
  final Color border;
  final Color labelColor;
  final Color valueColor;
  final Color dotColor;

  static const neutral = _BusyTone(
    background: Color(0xFFF5F6F8),
    border: Color(0xFFE5E7EB),
    labelColor: Color(0xFF6B7280),
    valueColor: Color(0xFF111827),
    dotColor: Color(0xFF9CA3AF),
  );

  factory _BusyTone.fromRate(double rate) {
    if (rate >= 0.8) {
      return const _BusyTone(
        background: Color(0xFFFEF2F2),
        border: Color(0xFFFECACA),
        labelColor: Color(0xFF991B1B),
        valueColor: Color(0xFFB91C1C),
        dotColor: Color(0xFFEF4444),
      );
    }
    if (rate >= 0.55) {
      return const _BusyTone(
        background: Color(0xFFFFFBEB),
        border: Color(0xFFFDE68A),
        labelColor: Color(0xFF92400E),
        valueColor: Color(0xFFD97706),
        dotColor: Color(0xFFF59E0B),
      );
    }
    return const _BusyTone(
      background: Color(0xFFECFDF5),
      border: Color(0xFFA7F3D0),
      labelColor: Color(0xFF065F46),
      valueColor: Color(0xFF047857),
      dotColor: Color(0xFF10B981),
    );
  }
}

class _HeaderStatusData {
  const _HeaderStatusData({
    required this.text,
    required this.background,
    required this.border,
    required this.dot,
    required this.textColor,
  });

  final String text;
  final Color background;
  final Color border;
  final Color dot;
  final Color textColor;

  factory _HeaderStatusData.fromController(ReservationController controller) {
    if (controller.credentialsMissing) {
      return const _HeaderStatusData(
        text: '等待配置账号',
        background: Color(0xFFF3F4F6),
        border: Color(0xFFE5E7EB),
        dot: Color(0xFF9CA3AF),
        textColor: Color(0xFF4B5563),
      );
    }
    if (controller.networkHealth == NetworkHealth.offline) {
      return const _HeaderStatusData(
        text: '网络不可用',
        background: Color(0xFFFEF2F2),
        border: Color(0xFFFECACA),
        dot: Color(0xFFEF4444),
        textColor: Color(0xFF991B1B),
      );
    }
    if (controller.networkHealth == NetworkHealth.slow) {
      final latency = controller.networkLatencyMs;
      return _HeaderStatusData(
        text: latency == null ? '网络高延时' : '网络高延时 ${latency}ms',
        background: const Color(0xFFFFFBEB),
        border: const Color(0xFFFDE68A),
        dot: const Color(0xFFF59E0B),
        textColor: const Color(0xFF92400E),
      );
    }
    if (controller.isRefreshing || controller.isInitializing) {
      return const _HeaderStatusData(
        text: '实时同步中',
        background: Color(0xFFECFDF5),
        border: Color(0xFFA7F3D0),
        dot: Color(0xFF10B981),
        textColor: Color(0xFF065F46),
      );
    }
    if (controller.errorMessage != null) {
      return const _HeaderStatusData(
        text: '最近刷新异常',
        background: Color(0xFFFEF2F2),
        border: Color(0xFFFECACA),
        dot: Color(0xFFEF4444),
        textColor: Color(0xFF991B1B),
      );
    }
    final latency = controller.networkLatencyMs;
    return _HeaderStatusData(
      text: latency == null ? '数据已连接' : '数据已连接 ${latency}ms',
      background: const Color(0xFFECFDF5),
      border: const Color(0xFFA7F3D0),
      dot: const Color(0xFF10B981),
      textColor: const Color(0xFF065F46),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.borderColor,
    required this.label,
    required this.scale,
  });

  final Color color;
  final Color borderColor;
  final String label;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: scale.v(10),
          height: scale.v(10),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(scale.v(3)),
            border: Border.all(color: borderColor),
          ),
        ),
        SizedBox(width: scale.v(6)),
        Text(
          label,
          style: TextStyle(
            fontSize: scale.text(11, 9, 12),
            color: const Color(0xFF6B7280),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _LegendLine extends StatelessWidget {
  const _LegendLine({required this.label, required this.scale});

  final String label;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: scale.v(16),
          height: scale.v(10),
          child: CustomPaint(painter: FreeMarkerPainter()),
        ),
        SizedBox(width: scale.v(6)),
        Text(
          label,
          style: TextStyle(
            fontSize: scale.text(11, 9, 12),
            color: const Color(0xFF6B7280),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.label, required this.scale});

  final String label;
  final DashboardScale scale;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: scale.v(8),
          height: scale.v(8),
          decoration: const BoxDecoration(
            color: Color(0xFF3B82F6),
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: scale.v(6)),
        Text(
          label,
          style: TextStyle(
            fontSize: scale.text(11, 9, 12),
            color: const Color(0xFF6B7280),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _BottomToolbar extends StatelessWidget {
  const _BottomToolbar({
    required this.controller,
    required this.scale,
    required this.onOpenSettings,
  });

  final ReservationController controller;
  final DashboardScale scale;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final dates = controller.visibleDates;
    final todayDate = dates.isNotEmpty ? dates.first : controller.selectedDate;
    final areas = controller.availableAreas;
    return Container(
      height: scale.toolbarHeight,
      padding: EdgeInsets.symmetric(horizontal: scale.v(18)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scale.radius),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Text(
            '活动室',
            style: TextStyle(
              fontSize: scale.text(13, 11, 15),
              color: const Color(0xFF6B7280),
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(width: scale.v(10)),
          _AreaPillButton(
            active: controller.selectedAreaId == null,
            label: '全部',
            scale: scale,
            onTap: () => controller.selectAreaFilter(null),
          ),
          for (final area in areas) ...[
            SizedBox(width: scale.v(8)),
            _AreaPillButton(
              active: controller.selectedAreaId == area.id,
              label: area.name,
              scale: scale,
              onTap: () => controller.selectAreaFilter(area.id),
            ),
          ],
          SizedBox(width: scale.v(18)),
          Container(
            width: 1,
            height: scale.v(28),
            color: const Color(0xFFE5E7EB),
          ),
          SizedBox(width: scale.v(18)),
          Text(
            '日期',
            style: TextStyle(
              fontSize: scale.text(13, 11, 15),
              color: const Color(0xFF6B7280),
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(width: scale.v(10)),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _DateChip(
                    option: todayDate,
                    active: controller.selectedDateKey == todayDate.key,
                    scale: scale,
                    onTap: () => controller.selectDate(todayDate.key),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: scale.v(12)),
          FilledButton.tonalIcon(
            onPressed: controller.isRefreshing
                ? null
                : controller.refreshCurrentSelection,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('刷新'),
          ),
          SizedBox(width: scale.v(10)),
          IconButton.filledTonal(
            onPressed: onOpenSettings,
            icon: const Icon(Icons.settings_outlined),
            tooltip: '设置',
          ),
        ],
      ),
    );
  }
}

class _AreaPillButton extends StatelessWidget {
  const _AreaPillButton({
    required this.active,
    required this.label,
    required this.scale,
    required this.onTap,
  });

  final bool active;
  final String label;
  final DashboardScale scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0xFF3B82F6) : const Color(0xFFF5F6F8),
      borderRadius: BorderRadius.circular(scale.v(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scale.v(12)),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: scale.v(14),
            vertical: scale.v(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: scale.text(13, 11, 15),
              color: active ? Colors.white : const Color(0xFF6B7280),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.option,
    required this.active,
    required this.scale,
    required this.onTap,
  });

  final DateOption option;
  final bool active;
  final DashboardScale scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final today = isSameDay(option.date, DateTime.now());
    return Material(
      color: active ? const Color(0xFFEFF6FF) : Colors.white,
      borderRadius: BorderRadius.circular(scale.v(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scale.v(12)),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: scale.v(12),
            vertical: scale.v(10),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(scale.v(12)),
            border: Border.all(
              color: active ? const Color(0xFF3B82F6) : const Color(0xFFE5E7EB),
            ),
          ),
          child: Row(
            children: [
              if (today) ...[
                Container(
                  width: scale.v(6),
                  height: scale.v(6),
                  decoration: const BoxDecoration(
                    color: Color(0xFF3B82F6),
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: scale.v(6)),
              ],
              Text(
                option.toolbarLabel,
                style: TextStyle(
                  fontSize: scale.text(12, 10, 13),
                  color: active
                      ? const Color(0xFF3B82F6)
                      : const Color(0xFF6B7280),
                  fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsOverlay extends StatefulWidget {
  const SettingsOverlay({
    super.key,
    required this.initialSettings,
    required this.scale,
    required this.configFilePath,
    required this.onCancel,
    required this.onSave,
  });

  final AppSettings initialSettings;
  final DashboardScale scale;
  final String configFilePath;
  final VoidCallback onCancel;
  final Future<void> Function(AppSettings settings) onSave;

  @override
  State<SettingsOverlay> createState() => _SettingsOverlayState();
}

class _SettingsOverlayState extends State<SettingsOverlay> {
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late RefreshIntervalPreset _interval;
  late bool _launchAtStartup;
  bool _saving = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(
      text: widget.initialSettings.username,
    );
    _passwordController = TextEditingController(
      text: widget.initialSettings.password,
    );
    _interval = widget.initialSettings.interval;
    _launchAtStartup = widget.initialSettings.launchAtStartup;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
    });
    try {
      await widget.onSave(
        widget.initialSettings.copyWith(
          username: _usernameController.text.trim(),
          password: _passwordController.text,
          interval: _interval,
          launchAtStartup: _launchAtStartup,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.scale;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: scale.v(420),
        padding: EdgeInsets.all(scale.v(18)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(scale.radius),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A000000),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.settings_outlined,
                  size: scale.v(22),
                  color: const Color(0xFF3B82F6),
                ),
                SizedBox(width: scale.v(8)),
                Text(
                  '系统设置',
                  style: TextStyle(
                    fontSize: scale.text(18, 16, 20),
                    color: const Color(0xFF111827),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            SizedBox(height: scale.v(8)),
            Text(
              '修改后点击保存才会生效，账号和密码将加密写入本地配置文件。',
              style: TextStyle(
                fontSize: scale.text(12, 10, 13),
                color: const Color(0xFF6B7280),
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
            SizedBox(height: scale.v(16)),
            _SettingsSection(
              title: '数据刷新',
              scale: scale,
              child: DropdownButtonFormField<RefreshIntervalPreset>(
                initialValue: _interval,
                decoration: const InputDecoration(labelText: '刷新间隔'),
                items: RefreshIntervalPreset.presets
                    .map(
                      (preset) => DropdownMenuItem<RefreshIntervalPreset>(
                        value: preset,
                        child: Text(preset.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _interval = value;
                  });
                },
              ),
            ),
            SizedBox(height: scale.v(12)),
            _SettingsSection(
              title: '系统',
              scale: scale,
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _launchAtStartup,
                title: const Text('开机自启'),
                subtitle: const Text('仅 Windows 打包后的 EXE 场景建议启用'),
                onChanged: (value) {
                  setState(() {
                    _launchAtStartup = value;
                  });
                },
              ),
            ),
            SizedBox(height: scale.v(12)),
            _SettingsSection(
              title: '账号',
              scale: scale,
              child: Column(
                children: [
                  TextField(
                    controller: _usernameController,
                    decoration: const InputDecoration(
                      labelText: '登录账号',
                      hintText: '请输入后台账号',
                    ),
                  ),
                  SizedBox(height: scale.v(12)),
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: '登录密码',
                      hintText: '请输入后台密码',
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: scale.v(12)),
            _SettingsSection(
              title: '配置文件',
              scale: scale,
              child: SelectableText(
                widget.configFilePath.isEmpty
                    ? '正在准备配置文件路径...'
                    : widget.configFilePath,
                style: TextStyle(
                  fontSize: scale.text(11, 10, 12),
                  color: const Color(0xFF6B7280),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: scale.v(18)),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _saving ? null : widget.onCancel,
                  child: const Text('取消'),
                ),
                SizedBox(width: scale.v(10)),
                FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? SizedBox(
                          width: scale.v(14),
                          height: scale.v(14),
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_saving ? '保存中' : '保存'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.scale,
    required this.child,
  });

  final String title;
  final DashboardScale scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(scale.v(14)),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(scale.v(14)),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: scale.text(12, 11, 13),
              color: const Color(0xFF6B7280),
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: scale.v(10)),
          child,
        ],
      ),
    );
  }
}

class FreeMarkerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final dashPaint = Paint()
      ..color = const Color(0xFFA7F3D0)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final dotPaint = Paint()..color = const Color(0xFF10B981);
    final centerY = size.height / 2;
    final startX = 0.0;
    final endX = size.width;
    final dashWidth = 4.0;
    final dashGap = 3.0;
    var current = startX + 4;
    while (current < endX - 4) {
      final next = math.min(current + dashWidth, endX - 4);
      canvas.drawLine(
        Offset(current, centerY),
        Offset(next, centerY),
        dashPaint,
      );
      current = next + dashGap;
    }
    canvas.drawLine(
      Offset(startX, size.height * 0.2),
      Offset(startX, size.height * 0.8),
      dashPaint,
    );
    canvas.drawLine(
      Offset(endX, size.height * 0.2),
      Offset(endX, size.height * 0.8),
      dashPaint,
    );
    canvas.drawCircle(Offset(size.width / 2, centerY), 2.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SegmentPalette {
  const SegmentPalette({
    required this.background,
    required this.border,
    required this.titleColor,
    required this.subtitleColor,
    required this.tagBackground,
    required this.tagBorder,
    required this.tagText,
    required this.avatarBackground,
    required this.gradientStart,
    required this.gradientEnd,
    required this.shadowColor,
  });

  final Color background;
  final Color border;
  final Color titleColor;
  final Color subtitleColor;
  final Color tagBackground;
  final Color tagBorder;
  final Color tagText;
  final Color avatarBackground;
  final Color gradientStart;
  final Color gradientEnd;
  final Color shadowColor;

  static final List<List<Color>> _orderThemes = [
    [Color(0xFFFDBA74), Color(0xFFF97316)],
    [Color(0xFF93C5FD), Color(0xFF3B82F6)],
    [Color(0xFF86EFAC), Color(0xFF22C55E)],
    [Color(0xFFFCA5A5), Color(0xFFEF4444)],
    [Color(0xFFD8B4FE), Color(0xFFA855F7)],
    [Color(0xFFFCD34D), Color(0xFFEAB308)],
    [Color(0xFF67E8F9), Color(0xFF06B6D4)],
    [Color(0xFFFDA4AF), Color(0xFFF43F5E)],
    [Color(0xFFA5B4FC), Color(0xFF6366F1)],
    [Color(0xFFFBD38D), Color(0xFFEA580C)],
  ];

  factory SegmentPalette.fromSegment(TimelineSegment segment) {
    if (segment.order != null) {
      final hash = segment.order!.stableKey.hashCode.abs();
      final theme = _orderThemes[hash % _orderThemes.length];
      return SegmentPalette(
        background: theme[0].withValues(alpha: 0.25),
        border: theme[0],
        titleColor: Colors.white,
        subtitleColor: Colors.white.withValues(alpha: 0.85),
        tagBackground: Colors.white.withValues(alpha: 0.2),
        tagBorder: Colors.white.withValues(alpha: 0.4),
        tagText: Colors.white,
        avatarBackground: theme[1],
        gradientStart: theme[0],
        gradientEnd: theme[1],
        shadowColor: theme[1].withValues(alpha: 0.3),
      );
    }
    if (_greyStatuses.contains(segment.placeStatus)) {
      return const SegmentPalette(
        background: Color(0xFFF3F4F6),
        border: Color(0xFFE5E7EB),
        titleColor: Color(0xFF4B5563),
        subtitleColor: Color(0xFF6B7280),
        tagBackground: Color(0xFFE5E7EB),
        tagBorder: Color(0xFFD1D5DB),
        tagText: Color(0xFF4B5563),
        avatarBackground: Color(0xFF6B7280),
        gradientStart: Color(0xFFF3F4F6),
        gradientEnd: Color(0xFFE5E7EB),
        shadowColor: Color(0x00000000),
      );
    }
    return const SegmentPalette(
      background: Color(0xFFFEF2F2),
      border: Color(0xFFFECACA),
      titleColor: Color(0xFFB91C1C),
      subtitleColor: Color(0xFFDC2626),
      tagBackground: Color(0xFFFEE2E2),
      tagBorder: Color(0xFFFCA5A5),
      tagText: Color(0xFFB91C1C),
      avatarBackground: Color(0xFFEF4444),
      gradientStart: Color(0xFFFEF2F2),
      gradientEnd: Color(0xFFFECACA),
      shadowColor: Color(0x00000000),
    );
  }
}

const Set<int> _greyStatuses = <int>{12, 13};
