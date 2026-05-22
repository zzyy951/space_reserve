import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

const String kAppTitle = '活动室预约看板';
const String kApiBaseUrl = 'https://admin.5laoban.com';
const int kAppointmentPageId = 100018;
const int kSingleInstancePort = 49876;
const int kTimelineStartSeconds = 12 * 3600 + 45 * 60;
const int kTimelineEndSeconds = 24 * 3600;

const Set<int> _busyStatuses = <int>{1, 2, 3, 4, 6, 7, 8, 9, 10, 11};
const Set<int> _unavailableStatuses = <int>{12, 13};

void shutdownLog(String message) {
  debugPrint('[shutdown ${DateTime.now().toIso8601String()}] $message');
}

class ReservationController extends ChangeNotifier {
  ReservationController({
    required ReserveApiClient apiClient,
    required DashboardConfigStore settingsStore,
    required WindowsStartupService startupService,
    required AppSettings initialSettings,
  }) : _apiClient = apiClient,
       _settingsStore = settingsStore,
       _startupService = startupService,
       _settings = initialSettings {
    _selectedDateKey = dateKey(_today());
    _buildVisibleDates();
  }

  final ReserveApiClient _apiClient;
  final DashboardConfigStore _settingsStore;
  final WindowsStartupService _startupService;

  AppSettings _settings;
  bool isInitializing = true;
  bool isRefreshing = false;
  String? errorMessage;
  String? storeName;
  DateTime? lastUpdated;
  String configFilePath = '';
  NetworkHealth _networkHealth = NetworkHealth.unknown;
  int? _networkLatencyMs;

  List<DateOption> visibleDates = const [];
  String _selectedDateKey = '';
  int? _selectedAreaId;
  Timer? _refreshTimer;
  Timer? _networkTimer;
  int _generation = 0;
  bool _disposed = false;

  final Map<String, UseInfoPayload> _cache = <String, UseInfoPayload>{};

  AppSettings get settings => _settings;
  String get selectedDateKey => _selectedDateKey;
  int? get selectedAreaId => _selectedAreaId;
  NetworkHealth get networkHealth => _networkHealth;
  int? get networkLatencyMs => _networkLatencyMs;
  bool get credentialsMissing =>
      _settings.username.isEmpty || _settings.password.isEmpty;

  DateOption get selectedDate {
    for (final option in visibleDates) {
      if (option.key == _selectedDateKey) {
        return option;
      }
    }
    return DateOption.fromDate(DateTime.now());
  }

  UseInfoPayload? get currentPayload => _cache[_selectedDateKey];

  List<AreaOption> get availableAreas {
    final areas = currentPayload?.areas ?? const <AreaOption>[];
    return _sortAreaOptionsForDisplay(areas);
  }

  List<AreaSection> get currentSections {
    final payload = currentPayload;
    if (payload == null) {
      return const <AreaSection>[];
    }
    final sections = _sortAreaSectionsForDisplay(payload.sections);
    if (_selectedAreaId == null) {
      return sections;
    }
    return sections
        .where((section) => section.area.id == _selectedAreaId)
        .toList(growable: false);
  }

  int get visiblePlacesCount => currentSections.fold<int>(
    0,
    (sum, section) => sum + section.places.length,
  );

  int get bookedSlots => currentSections.fold<int>(
    0,
    (sum, section) => sum + AreaStats.fromPlaces(section.places).bookedSlots,
  );

  int get freeSlots => currentSections.fold<int>(
    0,
    (sum, section) => sum + AreaStats.fromPlaces(section.places).freeSlots,
  );

  int get totalSlots => currentSections.fold<int>(
    0,
    (sum, section) => sum + AreaStats.fromPlaces(section.places).totalSlots,
  );

  String get lastUpdatedText {
    final value = lastUpdated;
    if (value == null) {
      return '--:--:--';
    }
    return formatClock(value, showSeconds: true);
  }

  double refreshProgress(DateTime now) {
    final updated = lastUpdated;
    if (updated == null) {
      return 0;
    }
    final total = _settings.interval.duration.inSeconds;
    if (total <= 0) {
      return 0;
    }
    final elapsed = now.difference(updated).inSeconds;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  AreaStats areaStats(int areaId) {
    final payload = currentPayload;
    if (payload == null) {
      return AreaStats.empty;
    }
    for (final section in payload.sections) {
      if (section.area.id == areaId) {
        return AreaStats.fromPlaces(section.places);
      }
    }
    return AreaStats.empty;
  }

  Future<void> initialize() async {
    configFilePath = await _settingsStore.configPath();
    await _syncLaunchAtStartup();
    _scheduleTimer();
    await _checkNetworkHealth();
    _scheduleNetworkTimer();
    if (!credentialsMissing) {
      await refreshCurrentSelection();
    }
    isInitializing = false;
    _notifyListenersIfAlive();
  }

  Future<void> updateSettings(
    AppSettings settings, {
    bool refreshAfterSave = false,
  }) async {
    _settings = settings;
    await _settingsStore.save(settings);
    await _syncLaunchAtStartup();
    _scheduleTimer();
    _notifyListenersIfAlive();
    if (refreshAfterSave && !credentialsMissing) {
      await refreshCurrentSelection(forceRelogin: true);
    }
  }

  Future<void> selectDate(String dateKeyValue) async {
    _selectedDateKey = dateKeyValue;
    _syncAreaFilterWithPayload();
    _notifyListenersIfAlive();
    if (_cache.containsKey(dateKeyValue)) {
      return;
    }
    await refreshCurrentSelection();
  }

  void selectAreaFilter(int? areaId) {
    _selectedAreaId = areaId;
    _notifyListenersIfAlive();
  }

  Future<void> handleDayRollover() async {
    final didRollDateWindow = _syncDateWindowWithToday();
    if (!didRollDateWindow) {
      return;
    }
    _notifyListenersIfAlive();
    if (!credentialsMissing) {
      await refreshCurrentSelection();
    }
  }

  Future<void> refreshCurrentSelection({bool forceRelogin = false}) async {
    final didRollDateWindow = _syncDateWindowWithToday();
    if (credentialsMissing || isRefreshing) {
      if (didRollDateWindow) {
        _notifyListenersIfAlive();
      }
      return;
    }
    isRefreshing = true;
    errorMessage = null;
    final generation = ++_generation;
    _notifyListenersIfAlive();

    try {
      await _apiClient.ensureSession(
        username: _settings.username,
        password: _settings.password,
        forceRelogin: forceRelogin,
      );
      storeName = _apiClient.storeName;

      final requestDateKey = _selectedDateKey;
      final newPayload = await _loadCompletePayload(requestDateKey);
      final payload = UseInfoPayload.withPreservedHistory(
        _cache[requestDateKey],
        newPayload,
      );
      _cache[requestDateKey] = payload;
      _syncAreaFilterWithPayload();
      lastUpdated = DateTime.now();
      _notifyListenersIfAlive();
      unawaited(_prefetchVisibleWeek(generation));
    } catch (error) {
      errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      isRefreshing = false;
      isInitializing = false;
      _notifyListenersIfAlive();
    }
  }

  Future<void> _prefetchVisibleWeek(int generation) async {
    if (credentialsMissing) {
      return;
    }
    for (final date in visibleDates) {
      if (generation != _generation) {
        return;
      }
      if (_cache.containsKey(date.key)) {
        continue;
      }
      try {
        final newPayload = await _loadCompletePayload(date.key);
        final payload = UseInfoPayload.withPreservedHistory(
          _cache[date.key],
          newPayload,
        );
        _cache[date.key] = payload;
        if (date.key == _selectedDateKey) {
          _syncAreaFilterWithPayload();
          _notifyListenersIfAlive();
        }
      } catch (_) {
        return;
      }
    }
  }

  Future<void> _syncLaunchAtStartup() async {
    final actual = await _startupService.isEnabled();
    if (_settings.launchAtStartup != actual) {
      await _startupService.setEnabled(_settings.launchAtStartup);
    }
  }

  void _scheduleTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(_settings.interval.duration, (_) {
      unawaited(refreshCurrentSelection());
    });
  }

  void _scheduleNetworkTimer() {
    _networkTimer?.cancel();
    _networkTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      unawaited(_checkNetworkHealth());
    });
  }

  Future<void> _checkNetworkHealth() async {
    try {
      final result = await Process.run('ping', <String>[
        '-n',
        '1',
        'www.baidu.com',
      ]);
      if (result.exitCode != 0) {
        _networkHealth = NetworkHealth.offline;
        _networkLatencyMs = null;
        _notifyListenersIfAlive();
        return;
      }

      final output = '${result.stdout}\n${result.stderr}';
      final match =
          RegExp(
            r'time[=<]\s*(\d+)\s*ms',
            caseSensitive: false,
          ).firstMatch(output) ??
          RegExp(
            r'时间[=<]\s*(\d+)\s*ms',
            caseSensitive: false,
          ).firstMatch(output);
      final latency = int.tryParse(match?.group(1) ?? '');
      _networkLatencyMs = latency;

      if (latency == null) {
        _networkHealth = NetworkHealth.online;
      } else if (latency >= 180) {
        _networkHealth = NetworkHealth.slow;
      } else {
        _networkHealth = NetworkHealth.online;
      }
    } catch (_) {
      _networkHealth = NetworkHealth.offline;
      _networkLatencyMs = null;
    }
    _notifyListenersIfAlive();
  }

  Future<UseInfoPayload> _loadCompletePayload(String dateKeyValue) async {
    final initialPayload = await _apiClient.fetchUseInfo(dateKey: dateKeyValue);
    final payloads = <UseInfoPayload>[initialPayload];
    final areaIds = initialPayload.areas
        .map((area) => area.id)
        .where((id) => id > 0)
        .toSet()
        .toList(growable: false);
    for (final areaId in areaIds) {
      payloads.add(
        await _apiClient.fetchUseInfo(dateKey: dateKeyValue, areaId: areaId),
      );
    }
    return UseInfoPayload.merge(payloads);
  }

  void _syncAreaFilterWithPayload() {
    final payload = currentPayload;
    if (payload == null) {
      return;
    }
    final hasArea = payload.areas.any((area) => area.id == _selectedAreaId);
    if (!hasArea) {
      _selectedAreaId = null;
    }
  }

  bool _syncDateWindowWithToday() {
    final today = _today();
    final todayKey = dateKey(today);
    if (visibleDates.isNotEmpty && visibleDates.first.key == todayKey) {
      return false;
    }

    final previousStartKey = visibleDates.isNotEmpty
        ? visibleDates.first.key
        : '';
    final previousSelectedKey = _selectedDateKey;

    _buildVisibleDates(start: today);
    _cache.removeWhere((key, _) => key.compareTo(todayKey) < 0);

    final shouldSelectToday =
        previousSelectedKey.isEmpty ||
        previousSelectedKey == previousStartKey ||
        !visibleDates.any((option) => option.key == previousSelectedKey);
    if (shouldSelectToday) {
      _selectedDateKey = todayKey;
      _syncAreaFilterWithPayload();
    }
    return true;
  }

  void _buildVisibleDates({DateTime? start}) {
    final windowStart = start ?? _today();
    visibleDates = List<DateOption>.generate(
      8,
      (index) => DateOption.fromDate(windowStart.add(Duration(days: index))),
      growable: false,
    );
  }

  @override
  void dispose() {
    final stopwatch = Stopwatch()..start();
    shutdownLog('ReservationController.dispose start');
    _disposed = true;
    _generation++;
    _refreshTimer?.cancel();
    _networkTimer?.cancel();
    shutdownLog(
      'ReservationController.dispose timers canceled in ${stopwatch.elapsedMilliseconds}ms',
    );
    _apiClient.close();
    shutdownLog(
      'ReservationController.dispose api client closed in ${stopwatch.elapsedMilliseconds}ms',
    );
    super.dispose();
    shutdownLog(
      'ReservationController.dispose finished in ${stopwatch.elapsedMilliseconds}ms',
    );
  }

  void _notifyListenersIfAlive() {
    if (_disposed) {
      return;
    }
    notifyListeners();
  }
}

class ReserveApiClient {
  ReserveApiClient() : _client = HttpClient();

  final HttpClient _client;
  final Map<String, String> _cookies = <String, String>{};
  int? _merchantId;
  int? _storeId;
  String? storeName;

  bool get _hasSession =>
      _merchantId != null && _storeId != null && _cookies.isNotEmpty;

  Future<void> ensureSession({
    required String username,
    required String password,
    bool forceRelogin = false,
  }) async {
    if (_hasSession && !forceRelogin) {
      return;
    }
    await _login(username: username, password: password);
    await _loadMyInfo();
  }

  Future<UseInfoPayload> fetchUseInfo({
    required String dateKey,
    int? areaId,
  }) async {
    if (_merchantId == null || _storeId == null) {
      throw Exception('当前未完成登录，无法获取预约数据。');
    }
    final response = await _request(
      path: '/admin/place/useinfo',
      method: 'POST',
      data: <String, String>{
        'aid': areaId?.toString() ?? '',
        'date': dateKey,
        'store': _storeId.toString(),
      },
      extraHeaders: <String, String>{
        'mid': _merchantId.toString(),
        'pageId': '$kAppointmentPageId',
      },
    );
    final code = response['code'] as int? ?? -1;
    if (code != 100) {
      throw Exception(response['msg']?.toString() ?? '获取预约信息失败');
    }
    return UseInfoPayload.fromJson(response['result'] as Map<String, dynamic>);
  }

  Future<void> _login({
    required String username,
    required String password,
  }) async {
    _cookies.clear();
    final response = await _request(
      path: '/admin/login/login',
      method: 'POST',
      data: <String, String>{'username': username, 'passwd': password},
    );
    final code = response['code'] as int? ?? -1;
    if (code != 100) {
      throw Exception(response['msg']?.toString() ?? '登录失败');
    }
  }

  Future<void> _loadMyInfo() async {
    final response = await _request(path: '/admin/admin/myinfo', method: 'GET');
    final code = response['code'] as int? ?? -1;
    if (code != 100) {
      throw Exception(response['msg']?.toString() ?? '获取门店信息失败');
    }
    final result = response['result'] as Map<String, dynamic>;
    final merchant = result['merchant'] as Map<String, dynamic>?;
    final children =
        (merchant?['children'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .toList(growable: false);
    if (merchant == null || children.isEmpty) {
      throw Exception('未找到可用门店信息。');
    }
    _merchantId = readInt(merchant['id']);
    final child = children.first;
    _storeId = readInt(child['id']);
    storeName = child['name']?.toString();
  }

  Future<Map<String, dynamic>> _request({
    required String path,
    required String method,
    Map<String, String>? data,
    Map<String, String>? extraHeaders,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final uri = method == 'GET'
        ? Uri.parse(kApiBaseUrl + path).replace(
            queryParameters: <String, String>{
              ...?data,
              'timestamp_private': '$timestamp',
            },
          )
        : Uri.parse(kApiBaseUrl + path);

    final request = await _client.openUrl(method, uri);
    request.headers.set(
      HttpHeaders.acceptHeader,
      'application/json, text/plain, */*',
    );
    request.headers.set('Origin', kApiBaseUrl);
    request.headers.set(HttpHeaders.refererHeader, '$kApiBaseUrl/');
    request.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0');
    request.headers.set('applet-token', _buildAppletToken(path, timestamp));
    request.headers.set('trace-id', _randomTraceId());
    request.headers.set(
      'timezone-offset',
      '${-DateTime.now().timeZoneOffset.inMilliseconds}',
    );
    extraHeaders?.forEach(request.headers.set);

    for (final entry in _cookies.entries) {
      request.cookies.add(Cookie(entry.key, entry.value));
    }

    if (method == 'POST') {
      request.headers.contentType = ContentType.parse(
        'application/x-www-form-urlencoded',
      );
      final payload = <String, String>{
        ...?data,
        'timestamp_private': '$timestamp',
      };
      request.write(Uri(queryParameters: payload).query);
    }

    final response = await request.close();
    for (final cookie in response.cookies) {
      _cookies[cookie.name] = cookie.value;
    }

    final bytes = await consolidateHttpClientResponseBytes(response);
    final body = utf8.decode(bytes);
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('接口返回格式不正确');
    }
    return decoded;
  }

  String _buildAppletToken(String path, int timestamp) {
    final raw =
        '$kApiBaseUrl/${path.replaceFirst(RegExp(r'^/+'), '')}$timestamp$kApiBaseUrl/';
    return md5.convert(utf8.encode(raw)).toString();
  }

  String _randomTraceId() {
    final random = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  void close() {
    _client.close(force: true);
  }
}

class UseInfoPayload {
  UseInfoPayload({
    required this.areas,
    required this.places,
    required this.sections,
  });

  final List<AreaOption> areas;
  final List<PlaceColumn> places;
  final List<AreaSection> sections;

  factory UseInfoPayload.fromJson(Map<String, dynamic> json) {
    final rawAreas = (json['area'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(AreaOption.fromJson)
        .toList(growable: false);
    final areaNames = <int, String>{
      for (final area in rawAreas) area.id: area.name,
    };
    final rawPlaces = (json['place'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map((item) => PlaceColumn.fromJson(item, areaNames))
        .toList(growable: false);
    final sections = rawAreas
        .map(
          (area) => AreaSection(
            area: area,
            places: rawPlaces
                .where((place) => place.areaId == area.id)
                .toList(growable: false),
          ),
        )
        .where((section) => section.places.isNotEmpty)
        .toList(growable: false);
    return UseInfoPayload(
      areas: rawAreas,
      places: rawPlaces,
      sections: sections,
    );
  }

  factory UseInfoPayload.merge(List<UseInfoPayload> payloads) {
    final areaMap = <int, AreaOption>{};
    final placeSlotMap = <int, Map<String, TimeSlot>>{};
    final placeMetaMap = <int, PlaceColumn>{};

    for (final payload in payloads) {
      for (final area in payload.areas) {
        areaMap.putIfAbsent(area.id, () => area);
      }
      for (final place in payload.places) {
        placeMetaMap[place.id] = place;
        final slotMap = placeSlotMap.putIfAbsent(
          place.id,
          () => <String, TimeSlot>{},
        );
        for (final slot in place.slots) {
          slotMap['${slot.startTimestamp}_${slot.endTimestamp}'] = slot;
        }
      }
    }

    final mergedAreas = areaMap.values.toList(growable: false);
    final mergedPlaces =
        placeMetaMap.entries
            .map((entry) {
              final meta = entry.value;
              final slots = placeSlotMap[entry.key]!.values.toList(
                growable: false,
              )..sort((a, b) => a.startTimestamp.compareTo(b.startTimestamp));
              return PlaceColumn(
                id: meta.id,
                areaId: meta.areaId,
                areaName: meta.areaName,
                title: meta.title,
                description: meta.description,
                slots: slots,
              );
            })
            .toList(growable: false)
          ..sort((left, right) {
            final areaCompare = left.areaId.compareTo(right.areaId);
            if (areaCompare != 0) {
              return areaCompare;
            }
            return left.id.compareTo(right.id);
          });

    return UseInfoPayload(
      areas: mergedAreas,
      places: mergedPlaces,
      sections: _buildSections(mergedAreas, mergedPlaces),
    );
  }

  factory UseInfoPayload.withPreservedHistory(
    UseInfoPayload? oldPayload,
    UseInfoPayload newPayload,
  ) {
    if (oldPayload == null) {
      return newPayload;
    }
    final oldPlaceMap = <int, PlaceColumn>{
      for (final place in oldPayload.places) place.id: place,
    };
    final newPlaceIds = <int>{};
    final mergedPlaces = <PlaceColumn>[];
    for (final newPlace in newPayload.places) {
      newPlaceIds.add(newPlace.id);
      final oldPlace = oldPlaceMap[newPlace.id];
      if (oldPlace == null) {
        mergedPlaces.add(newPlace);
        continue;
      }

      final newSlotKeys = <String>{
        for (final slot in newPlace.slots)
          '${slot.startTimestamp}_${slot.endTimestamp}',
      };
      final preservedOldSlots = oldPlace.slots
          .where(
            (slot) => !newSlotKeys.contains(
              '${slot.startTimestamp}_${slot.endTimestamp}',
            ),
          )
          .toList(growable: false);
      if (preservedOldSlots.isEmpty) {
        mergedPlaces.add(newPlace);
      } else {
        final allSlots = [...preservedOldSlots, ...newPlace.slots]
          ..sort((a, b) => a.startTimestamp.compareTo(b.startTimestamp));
        mergedPlaces.add(
          PlaceColumn(
            id: newPlace.id,
            areaId: newPlace.areaId,
            areaName: newPlace.areaName,
            title: newPlace.title,
            description: newPlace.description,
            slots: allSlots,
          ),
        );
      }
    }
    for (final oldPlace in oldPayload.places) {
      if (!newPlaceIds.contains(oldPlace.id)) {
        mergedPlaces.add(oldPlace);
      }
    }
    mergedPlaces.sort((a, b) {
      final areaCompare = a.areaId.compareTo(b.areaId);
      if (areaCompare != 0) {
        return areaCompare;
      }
      return a.id.compareTo(b.id);
    });
    final mergedAreas = <int, AreaOption>{
      for (final area in newPayload.areas) area.id: area,
      for (final area in oldPayload.areas) area.id: area,
    };
    final areas = mergedAreas.values.toList(growable: false);
    return UseInfoPayload(
      areas: areas,
      places: mergedPlaces,
      sections: _buildSections(areas, mergedPlaces),
    );
  }

  static List<AreaSection> _buildSections(
    List<AreaOption> areas,
    List<PlaceColumn> places,
  ) {
    final sections = areas
        .map(
          (area) => AreaSection(
            area: area,
            places: places
                .where((place) => place.areaId == area.id)
                .toList(growable: false),
          ),
        )
        .where((section) => section.places.isNotEmpty)
        .toList(growable: false);

    if (sections.isNotEmpty) {
      return sections;
    }

    final fallbackAreaNames = <int, String>{
      for (final place in places) place.areaId: place.areaName,
    };
    return fallbackAreaNames.entries
        .map(
          (entry) => AreaSection(
            area: AreaOption(id: entry.key, name: entry.value),
            places: places
                .where((place) => place.areaId == entry.key)
                .toList(growable: false),
          ),
        )
        .toList(growable: false);
  }
}

class AreaOption {
  const AreaOption({required this.id, required this.name});

  final int id;
  final String name;

  factory AreaOption.fromJson(Map<String, dynamic> json) {
    return AreaOption(
      id: readInt(json['key']),
      name: json['val']?.toString() ?? '-',
    );
  }
}

class AreaSection {
  const AreaSection({required this.area, required this.places});

  final AreaOption area;
  final List<PlaceColumn> places;
}

class PlaceColumn {
  const PlaceColumn({
    required this.id,
    required this.areaId,
    required this.areaName,
    required this.title,
    required this.description,
    required this.slots,
  });

  final int id;
  final int areaId;
  final String areaName;
  final String title;
  final String description;
  final List<TimeSlot> slots;

  factory PlaceColumn.fromJson(
    Map<String, dynamic> json,
    Map<int, String> areaNames,
  ) {
    final areaId = readInt(json['aid']);
    final slots = (json['list'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(TimeSlot.fromJson)
        .toList(growable: false);
    return PlaceColumn(
      id: readInt(json['pid']),
      areaId: areaId,
      areaName: areaNames[areaId] ?? '-',
      title: json['title']?.toString() ?? json['titlee']?.toString() ?? '-',
      description: json['content']?.toString() ?? '',
      slots: slots,
    );
  }
}

class TimeSlot {
  const TimeSlot({
    required this.label,
    required this.startTimestamp,
    required this.endTimestamp,
    required this.flag,
    required this.statusName,
    required this.statusText,
    required this.placeStatus,
    required this.order,
  });

  final String label;
  final int startTimestamp;
  final int endTimestamp;
  final bool flag;
  final String statusName;
  final String statusText;
  final int placeStatus;
  final OrderInfo? order;

  bool get isBooked => order != null || _busyStatuses.contains(placeStatus);
  bool get isUnavailable => _unavailableStatuses.contains(placeStatus);
  bool get isFree => !isBooked && !isUnavailable;

  factory TimeSlot.fromJson(Map<String, dynamic> json) {
    final orderJson = json['order'];
    final order = orderJson is Map<String, dynamic>
        ? OrderInfo.fromJson(orderJson)
        : null;
    final statusNameValue = json['fname']?.toString().trim();
    final secondary = json['sfname']?.toString().trim();
    return TimeSlot(
      label: json['label']?.toString() ?? '-',
      startTimestamp: readInt(json['start']),
      endTimestamp: readInt(json['end']),
      flag: json['flag'] == true,
      statusName: (statusNameValue == null || statusNameValue.isEmpty)
          ? '空闲'
          : statusNameValue,
      statusText: (secondary == null || secondary.isEmpty)
          ? '点击色块查看明细'
          : secondary,
      placeStatus: readInt(json['place_status']),
      order: order,
    );
  }
}

class OrderInfo {
  const OrderInfo({
    required this.userName,
    required this.phone,
    required this.dateTime,
    required this.payTypeName,
    required this.useTime,
    required this.orderId,
    this.avatarUrl,
  });

  final String userName;
  final String phone;
  final String dateTime;
  final String payTypeName;
  final String useTime;
  final String orderId;
  final String? avatarUrl;

  String get safeAvatarUrl => avatarUrl?.trim() ?? '';

  String get stableKey =>
      orderId.isNotEmpty ? orderId : '$userName|$phone|$dateTime';

  bool get hasAvatar => safeAvatarUrl.isNotEmpty && safeAvatarUrl != '-';

  String get maskedPhone => phone;

  String get shortRange {
    final parts = dateTime.split(' ');
    return parts.length > 1 ? parts[1] : dateTime;
  }

  factory OrderInfo.fromJson(Map<String, dynamic> json) {
    return OrderInfo(
      userName: json['user_name']?.toString() ?? '-',
      phone: json['phone']?.toString() ?? '-',
      dateTime: json['date_time']?.toString() ?? '-',
      payTypeName: json['pay_type_name']?.toString() ?? '-',
      useTime: json['use_time']?.toString() ?? '-',
      orderId: json['oid']?.toString() ?? '-',
      avatarUrl: json['avatar']?.toString(),
    );
  }
}

class TimelineSegment {
  const TimelineSegment({
    required this.startFraction,
    required this.endFraction,
    required this.title,
    required this.subtitle,
    required this.timeText,
    required this.placeStatus,
    required this.order,
    required this.isFree,
  });

  final double startFraction;
  final double endFraction;
  final String title;
  final String subtitle;
  final String timeText;
  final int placeStatus;
  final OrderInfo? order;
  final bool isFree;

  double get widthFraction => (endFraction - startFraction).clamp(0.0, 1.0);
}

class TimelineScaleLayout {
  const TimelineScaleLayout._();

  factory TimelineScaleLayout.fromPlaces(List<PlaceColumn> places) {
    return const TimelineScaleLayout._();
  }

  List<int> get rulerTickSeconds {
    final ticks = <int>[];
    for (
      var second = kTimelineStartSeconds;
      second < kTimelineEndSeconds;
      second += 3600
    ) {
      ticks.add(second);
    }
    return ticks;
  }

  double fractionForEpoch(int epochSeconds) {
    return fractionForSeconds(_secondsOfDayFromEpoch(epochSeconds));
  }

  double fractionForDateTime(DateTime value) {
    return fractionForSeconds(
      value.hour * 3600 + value.minute * 60 + value.second,
    );
  }

  double fractionForSeconds(int seconds) {
    if (seconds <= kTimelineStartSeconds) {
      return 0;
    }
    if (seconds >= kTimelineEndSeconds) {
      return 1;
    }
    return ((seconds - kTimelineStartSeconds) /
            (kTimelineEndSeconds - kTimelineStartSeconds))
        .clamp(0.0, 1.0)
        .toDouble();
  }
}

class AreaStats {
  const AreaStats({
    required this.bookedSlots,
    required this.freeSlots,
    required this.unavailableSlots,
    required this.totalSlots,
  });

  final int bookedSlots;
  final int freeSlots;
  final int unavailableSlots;
  final int totalSlots;

  String get summaryText => '$bookedSlots 预约 / $freeSlots 空闲';
  double get busyRate => totalSlots == 0 ? 0 : bookedSlots / totalSlots;
  int get busyPercent => (busyRate * 100).round();
  String get busyPercentText => '$busyPercent%';

  static const AreaStats empty = AreaStats(
    bookedSlots: 0,
    freeSlots: 0,
    unavailableSlots: 0,
    totalSlots: 0,
  );

  factory AreaStats.fromPlaces(List<PlaceColumn> places) {
    var booked = 0;
    var free = 0;
    var unavailable = 0;
    var total = 0;
    for (final place in places) {
      for (final slot in place.slots) {
        total++;
        if (slot.isFree) {
          free++;
        } else if (slot.isUnavailable) {
          unavailable++;
        } else {
          booked++;
        }
      }
    }
    return AreaStats(
      bookedSlots: booked,
      freeSlots: free,
      unavailableSlots: unavailable,
      totalSlots: total,
    );
  }
}

class DateOption {
  const DateOption({
    required this.key,
    required this.date,
    required this.toolbarLabel,
  });

  final String key;
  final DateTime date;
  final String toolbarLabel;

  factory DateOption.fromDate(DateTime date) {
    return DateOption(
      key: dateKey(date),
      date: date,
      toolbarLabel:
          '${twoDigits(date.month)}/${twoDigits(date.day)} 周${weekdayZh(date.weekday)}',
    );
  }
}

enum NetworkHealth { unknown, online, slow, offline }

class AppSettings {
  const AppSettings({
    required this.username,
    required this.password,
    required this.interval,
    required this.launchAtStartup,
  });

  final String username;
  final String password;
  final RefreshIntervalPreset interval;
  final bool launchAtStartup;

  AppSettings copyWith({
    String? username,
    String? password,
    RefreshIntervalPreset? interval,
    bool? launchAtStartup,
  }) {
    return AppSettings(
      username: username ?? this.username,
      password: password ?? this.password,
      interval: interval ?? this.interval,
      launchAtStartup: launchAtStartup ?? this.launchAtStartup,
    );
  }

  Map<String, dynamic> toStorage(CredentialCipher cipher) {
    return <String, dynamic>{
      'version': 1,
      'refreshInterval': interval.key,
      'launchAtStartup': launchAtStartup,
      'credentials': <String, dynamic>{
        'username': cipher.encryptText(username, scope: 'username'),
        'password': cipher.encryptText(password, scope: 'password'),
      },
    };
  }

  factory AppSettings.fromStorage(
    Map<String, dynamic> json,
    CredentialCipher cipher,
  ) {
    final credentials =
        json['credentials'] as Map<String, dynamic>? ??
        const <String, dynamic>{};
    return AppSettings(
      username: cipher.decryptText(
        credentials['username']?.toString() ?? '',
        scope: 'username',
      ),
      password: cipher.decryptText(
        credentials['password']?.toString() ?? '',
        scope: 'password',
      ),
      interval: RefreshIntervalPreset.fromKey(
        json['refreshInterval']?.toString(),
      ),
      launchAtStartup: json['launchAtStartup'] == true,
    );
  }

  static const AppSettings defaults = AppSettings(
    username: '',
    password: '',
    interval: RefreshIntervalPreset.fiveMinutes,
    launchAtStartup: false,
  );
}

class RefreshIntervalPreset {
  const RefreshIntervalPreset._(this.key, this.label, this.duration);

  final String key;
  final String label;
  final Duration duration;

  static const oneMinute = RefreshIntervalPreset._(
    '1m',
    '1分钟',
    Duration(minutes: 1),
  );
  static const fiveMinutes = RefreshIntervalPreset._(
    '5m',
    '5分钟',
    Duration(minutes: 5),
  );
  static const tenMinutes = RefreshIntervalPreset._(
    '10m',
    '10分钟',
    Duration(minutes: 10),
  );
  static const thirtyMinutes = RefreshIntervalPreset._(
    '30m',
    '30分钟',
    Duration(minutes: 30),
  );
  static const oneHour = RefreshIntervalPreset._(
    '1h',
    '1小时',
    Duration(hours: 1),
  );
  static const twoHours = RefreshIntervalPreset._(
    '2h',
    '2小时',
    Duration(hours: 2),
  );
  static const threeHours = RefreshIntervalPreset._(
    '3h',
    '3小时',
    Duration(hours: 3),
  );
  static const fiveHours = RefreshIntervalPreset._(
    '5h',
    '5小时',
    Duration(hours: 5),
  );
  static const twelveHours = RefreshIntervalPreset._(
    '12h',
    '12小时',
    Duration(hours: 12),
  );
  static const twentyFourHours = RefreshIntervalPreset._(
    '24h',
    '24小时',
    Duration(hours: 24),
  );

  static const presets = <RefreshIntervalPreset>[
    oneMinute,
    fiveMinutes,
    tenMinutes,
    thirtyMinutes,
    oneHour,
    twoHours,
    threeHours,
    fiveHours,
    twelveHours,
    twentyFourHours,
  ];

  static RefreshIntervalPreset fromKey(String? key) {
    for (final preset in presets) {
      if (preset.key == key) {
        return preset;
      }
    }
    return fiveMinutes;
  }
}

class DashboardConfigStore {
  DashboardConfigStore() : _cipher = CredentialCipher();

  final CredentialCipher _cipher;

  Future<String> configPath() async {
    final directory = await _configDirectory();
    return '${directory.path}${Platform.pathSeparator}dashboard_config.json';
  }

  Future<AppSettings> load() async {
    final file = File(await configPath());
    try {
      if (!await file.exists()) {
        await save(AppSettings.defaults);
        return AppSettings.defaults;
      }
      final content = await file.readAsString();
      if (content.trim().isEmpty) {
        await save(AppSettings.defaults);
        return AppSettings.defaults;
      }
      final decoded = jsonDecode(content);
      if (decoded is! Map<String, dynamic>) {
        await save(AppSettings.defaults);
        return AppSettings.defaults;
      }
      return AppSettings.fromStorage(decoded, _cipher);
    } catch (_) {
      await save(AppSettings.defaults);
      return AppSettings.defaults;
    }
  }

  Future<void> save(AppSettings settings) async {
    final file = File(await configPath());
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(settings.toStorage(_cipher)),
    );
  }

  Future<Directory> _configDirectory() async {
    final root = await getApplicationSupportDirectory();
    final directory = Directory(
      '${root.path}${Platform.pathSeparator}space_reserve',
    );
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }
}

class CredentialCipher {
  static const String _pepper = 'space_reserve_dashboard_v1';

  String encryptText(String value, {required String scope}) {
    if (value.isEmpty) {
      return '';
    }
    final keyBytes = _deriveKey(scope);
    final ivBytes = _deriveIv(scope);
    final encrypter = encrypt.Encrypter(
      encrypt.AES(
        encrypt.Key(Uint8List.fromList(keyBytes)),
        mode: encrypt.AESMode.cbc,
      ),
    );
    return encrypter
        .encrypt(value, iv: encrypt.IV(Uint8List.fromList(ivBytes)))
        .base64;
  }

  String decryptText(String value, {required String scope}) {
    if (value.isEmpty) {
      return '';
    }
    try {
      final keyBytes = _deriveKey(scope);
      final ivBytes = _deriveIv(scope);
      final encrypter = encrypt.Encrypter(
        encrypt.AES(
          encrypt.Key(Uint8List.fromList(keyBytes)),
          mode: encrypt.AESMode.cbc,
        ),
      );
      return encrypter.decrypt64(
        value,
        iv: encrypt.IV(Uint8List.fromList(ivBytes)),
      );
    } catch (_) {
      return '';
    }
  }

  List<int> _deriveKey(String scope) {
    final identity = _deviceIdentity();
    return sha256.convert(utf8.encode('$_pepper|$scope|$identity')).bytes;
  }

  List<int> _deriveIv(String scope) {
    final identity = _deviceIdentity();
    return md5.convert(utf8.encode('iv|$_pepper|$scope|$identity')).bytes;
  }

  String _deviceIdentity() {
    final user =
        Platform.environment['USERNAME'] ??
        Platform.environment['USER'] ??
        'user';
    return '${Platform.localHostname}|$user';
  }
}

class WindowsStartupService {
  static const String _runKey =
      r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';
  static const String _valueName = 'SpaceReserveDashboard';

  Future<bool> isEnabled() async {
    if (!_isWindowsDesktop) {
      return false;
    }
    final result = await Process.run('reg', <String>[
      'query',
      _runKey,
      '/v',
      _valueName,
    ]);
    return result.exitCode == 0;
  }

  Future<void> setEnabled(bool enabled) async {
    if (!_isWindowsDesktop) {
      return;
    }
    final executablePath = Platform.resolvedExecutable;
    if (!executablePath.toLowerCase().endsWith('.exe')) {
      return;
    }
    if (enabled) {
      await Process.run('reg', <String>[
        'add',
        _runKey,
        '/v',
        _valueName,
        '/t',
        'REG_SZ',
        '/d',
        '"$executablePath"',
        '/f',
      ]);
      return;
    }
    await Process.run('reg', <String>[
      'delete',
      _runKey,
      '/v',
      _valueName,
      '/f',
    ]);
  }

  bool get _isWindowsDesktop => !kIsWeb && Platform.isWindows;
}

class SingleInstanceGuard {
  static final List<ServerSocket> _heldLocks = <ServerSocket>[];
  ServerSocket? _serverSocket;

  Future<bool> acquire() async {
    if (kIsWeb) {
      return true;
    }
    try {
      _serverSocket = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        kSingleInstancePort,
        shared: false,
      );
      _heldLocks.add(_serverSocket!);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> release() async {
    final stopwatch = Stopwatch()..start();
    final socket = _serverSocket;
    if (socket == null) {
      shutdownLog('SingleInstanceGuard.release skipped: no socket');
      return;
    }
    shutdownLog('SingleInstanceGuard.release start');
    _serverSocket = null;
    _heldLocks.remove(socket);
    await socket.close();
    shutdownLog(
      'SingleInstanceGuard.release finished in ${stopwatch.elapsedMilliseconds}ms',
    );
  }
}

List<TimelineSegment> mergeTimelineSegments(
  List<TimeSlot> slots,
  TimelineScaleLayout timelineScale, {
  DateTime? now,
  bool isToday = false,
}) {
  final segments = <TimelineSegment>[];
  final nowSeconds = isToday && now != null
      ? now.hour * 3600 + now.minute * 60 + now.second
      : null;
  var index = 0;
  while (index < slots.length) {
    final slot = slots[index];
    final slotEndSeconds = _secondsOfDayFromEpoch(slot.endTimestamp);
    if (slotEndSeconds <= kTimelineStartSeconds) {
      index++;
      continue;
    }
    if (slot.isFree) {
      var end = index + 1;
      while (end < slots.length && slots[end].isFree) {
        end++;
      }
      final segmentEndSeconds = _secondsOfDayFromEpoch(
        slots[end - 1].endTimestamp,
      );
      if (nowSeconds != null && segmentEndSeconds <= nowSeconds) {
        index = end;
        continue;
      }
      segments.add(
        TimelineSegment(
          startFraction: timelineScale.fractionForEpoch(
            slots[index].startTimestamp,
          ),
          endFraction: timelineScale.fractionForEpoch(
            slots[end - 1].endTimestamp,
          ),
          title: '空闲',
          subtitle: '可预约',
          timeText: timeRangeFromEpochs(
            slots[index].startTimestamp,
            slots[end - 1].endTimestamp,
          ),
          placeStatus: 0,
          order: null,
          isFree: true,
        ),
      );
      index = end;
      continue;
    }

    if (slot.order != null) {
      final orderKey = slot.order!.stableKey;
      var end = index + 1;
      while (end < slots.length &&
          slots[end].order != null &&
          slots[end].order!.stableKey == orderKey) {
        end++;
      }
      final order = slot.order!;
      segments.add(
        TimelineSegment(
          startFraction: timelineScale.fractionForEpoch(
            slots[index].startTimestamp,
          ),
          endFraction: timelineScale.fractionForEpoch(
            slots[end - 1].endTimestamp,
          ),
          title: order.userName,
          subtitle: order.useTime,
          timeText: order.shortRange,
          placeStatus: slot.placeStatus,
          order: order,
          isFree: false,
        ),
      );
      index = end;
      continue;
    }

    final signature =
        '${slot.placeStatus}|${slot.statusName}|${slot.statusText}';
    var end = index + 1;
    while (end < slots.length) {
      final current = slots[end];
      final currentSignature =
          '${current.placeStatus}|${current.statusName}|${current.statusText}';
      if (current.order != null ||
          current.isFree ||
          currentSignature != signature) {
        break;
      }
      end++;
    }
    segments.add(
      TimelineSegment(
        startFraction: timelineScale.fractionForEpoch(
          slots[index].startTimestamp,
        ),
        endFraction: timelineScale.fractionForEpoch(
          slots[end - 1].endTimestamp,
        ),
        title: slot.statusName,
        subtitle: slot.statusText,
        timeText: timeRangeFromEpochs(
          slots[index].startTimestamp,
          slots[end - 1].endTimestamp,
        ),
        placeStatus: slot.placeStatus,
        order: null,
        isFree: false,
      ),
    );
    index = end;
  }
  return segments;
}

String timeRangeFromEpochs(int startEpoch, int endEpoch) {
  final start = DateTime.fromMillisecondsSinceEpoch(startEpoch * 1000);
  final end = DateTime.fromMillisecondsSinceEpoch(endEpoch * 1000);
  return '${formatClock(start)}-${formatClock(end)}';
}

String formatRulerSecond(int second) {
  final hour = second ~/ 3600;
  final rest = (second % 3600) ~/ 60;
  return '${twoDigits(hour)}:${twoDigits(rest)}';
}

List<AreaOption> _sortAreaOptionsForDisplay(List<AreaOption> areas) {
  final sorted = areas.toList(growable: false);
  sorted.sort((left, right) {
    final rankCompare = _areaDisplayRank(
      left.name,
    ).compareTo(_areaDisplayRank(right.name));
    if (rankCompare != 0) {
      return rankCompare;
    }
    return left.id.compareTo(right.id);
  });
  return sorted;
}

List<AreaSection> _sortAreaSectionsForDisplay(List<AreaSection> sections) {
  final sorted = sections.toList(growable: false);
  sorted.sort((left, right) {
    final rankCompare = _areaDisplayRank(
      left.area.name,
    ).compareTo(_areaDisplayRank(right.area.name));
    if (rankCompare != 0) {
      return rankCompare;
    }
    return left.area.id.compareTo(right.area.id);
  });
  return sorted;
}

int _areaDisplayRank(String areaName) {
  if (areaName.contains('台球')) {
    return 0;
  }
  if (areaName.contains('乒乓')) {
    return 1;
  }
  return 2;
}

String formatClock(DateTime value, {bool showSeconds = false}) {
  final base = '${twoDigits(value.hour)}:${twoDigits(value.minute)}';
  if (!showSeconds) {
    return base;
  }
  return '$base:${twoDigits(value.second)}';
}

bool isSameDay(DateTime left, DateTime right) {
  return left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;
}

String dateKey(DateTime date) {
  return '${date.year}${twoDigits(date.month)}${twoDigits(date.day)}';
}

String twoDigits(int value) => value.toString().padLeft(2, '0');

String weekdayZh(int weekday) {
  const names = <String>['一', '二', '三', '四', '五', '六', '日'];
  return names[(weekday - 1).clamp(0, 6)];
}

int readInt(Object? value) {
  if (value is int) {
    return value;
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

int _secondsOfDayFromEpoch(int epochSeconds) {
  final value = DateTime.fromMillisecondsSinceEpoch(epochSeconds * 1000);
  return value.hour * 3600 + value.minute * 60 + value.second;
}

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}
