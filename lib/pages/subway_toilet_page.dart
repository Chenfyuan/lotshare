import 'dart:ui';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:fl_amap/fl_amap.dart' as fl;
import '../main.dart';
import '../models/models.dart';
import 'review_page.dart';
import '../services/metro_service.dart';
import '../services/review_service.dart';
import '../widgets/app_toast.dart';
import '../l10n/app_localizations.dart';

class SubwayToiletPage extends StatefulWidget {
  const SubwayToiletPage({
    super.key,
    this.refreshTrigger = 0,
  });

  final int refreshTrigger;

  @override
  State<SubwayToiletPage> createState() => _SubwayToiletPageState();
}

class _SubwayToiletPageState extends State<SubwayToiletPage> {
  final MetroService _metroService = MetroService();
  final ReviewService _reviewService = ReviewService();
  final fl.FlAMapLocation _locationPlugin = fl.FlAMapLocation();

  String? _subwayCityCode;
  String? _subwayCityName;
  List<String> _subwayLines = [];
  List<MetroStation> _metroStations = [];
  List<MetroCity> _metroCities = [];
  List<MetroLine> _metroLines = [];
  bool _loadingMetroCities = true;
  bool _loadingMetroLines = false;
  bool _loadingMetroStations = false;
  String? _metroSelectorError;
  String? _metroStationsError;

  bool _locationInitialized = false;
  bool _isLocating = false;
  bool _isRefreshingRemote = false;
  String? _currentLocationLabel;
  String? _nearestRestroomStationLabel;

  bool get _isLocationPlatformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void didUpdateWidget(covariant SubwayToiletPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _reloadFromBackendOnEnter();
    }
  }

  @override
  void dispose() {
    _locationPlugin.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    await _loadMetroCities();
    await _refreshCurrentLocation(showErrors: false);
  }

  Future<void> _refreshCurrentLocation({required bool showErrors}) async {
    final coordinate = await _fetchAmapLocation(showErrors: showErrors);
    if (!mounted || coordinate == null) return;
    setState(() {
      _currentLocationLabel = coordinate.label;
    });
    await _focusNearestRestroomStation(
      coordinate: coordinate,
      showErrors: showErrors,
    );
  }

  Future<void> _loadMetroCities({bool forceRefresh = false}) async {
    setState(() {
      _loadingMetroCities = true;
      _metroSelectorError = null;
    });
    try {
      final cities = await _metroService.fetchCities(
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      MetroCity? selectedCity;
      if (_subwayCityCode != null) {
        for (final city in cities) {
          if (city.code == _subwayCityCode) {
            selectedCity = city;
            break;
          }
        }
      }
      selectedCity ??= cities.isNotEmpty ? cities.first : null;
      setState(() {
        _metroCities = cities;
        _loadingMetroCities = false;
        _metroLines = [];
        _subwayLines = [];
        _metroStations = [];
        _metroStationsError = null;
        if (selectedCity != null) {
          _subwayCityCode = selectedCity.code;
          _subwayCityName = selectedCity.name;
        }
      });
      if (selectedCity != null) {
        await _loadMetroLines(
          selectedCity.code,
          forceRefresh: forceRefresh,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingMetroCities = false;
        _metroSelectorError = '加载城市失败';
        _metroStations = [];
        _loadingMetroStations = false;
        _metroStationsError = null;
      });
    }
  }

  Future<void> _onCityChanged(String? cityCode) async {
    if (cityCode == null || cityCode == _subwayCityCode) return;
    MetroCity? targetCity;
    for (final city in _metroCities) {
      if (city.code == cityCode) {
        targetCity = city;
        break;
      }
    }
    final city = targetCity;
    if (city == null) return;
    setState(() {
      _subwayCityCode = city.code;
      _subwayCityName = city.name;
      _metroLines = [];
      _subwayLines = [];
      _metroStations = [];
      _metroStationsError = null;
    });
    await _loadMetroLines(city.code);
  }

  Future<void> _loadMetroLines(
    String cityCode, {
    bool forceRefresh = false,
  }) async {
    setState(() {
      _loadingMetroLines = true;
      _metroSelectorError = null;
    });
    try {
      final lines = await _metroService.fetchLines(
        cityCode,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      final sortedLines = [...lines]..sort((a, b) {
          final aId = a.id;
          final bId = b.id;
          if (aId == null && bId == null) {
            return a.name.compareTo(b.name);
          }
          if (aId == null) return 1;
          if (bId == null) return -1;
          return aId.compareTo(bId);
        });
      final validLineNames = sortedLines.map((line) => line.name).toSet();
      var nextSelectedLines = _subwayLines
          .where((lineName) => validLineNames.contains(lineName))
          .toList();
      if (nextSelectedLines.isEmpty && sortedLines.isNotEmpty) {
        nextSelectedLines = [sortedLines.first.name];
      }
      MetroLine? selectedLine;
      if (nextSelectedLines.isNotEmpty) {
        final selectedName = nextSelectedLines.first;
        for (final line in sortedLines) {
          if (line.name == selectedName) {
            selectedLine = line;
            break;
          }
        }
      }
      setState(() {
        _metroLines = sortedLines;
        _subwayLines = nextSelectedLines;
        _loadingMetroLines = false;
      });
      if (selectedLine != null) {
        await _loadMetroStations(
          cityCode: cityCode,
          lineCode: selectedLine.code,
          forceRefresh: forceRefresh,
        );
      } else {
        setState(() {
          _metroStations = [];
          _loadingMetroStations = false;
          _metroStationsError = null;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _metroLines = [];
        _loadingMetroLines = false;
        _metroSelectorError = '加载线路失败';
        _metroStations = [];
        _loadingMetroStations = false;
        _metroStationsError = null;
      });
    }
  }

  Future<void> _reloadFromBackendOnEnter() async {
    if (_isRefreshingRemote) return;
    _isRefreshingRemote = true;
    try {
      await _loadMetroCities(forceRefresh: true);
      await _refreshCurrentLocation(showErrors: false);
    } finally {
      _isRefreshingRemote = false;
    }
  }

  Future<void> _focusNearestRestroomStation({
    required _LocationCoordinate coordinate,
    required bool showErrors,
  }) async {
    final cityCode = _subwayCityCode;
    if (cityCode == null || _metroLines.isEmpty) {
      return;
    }

    _NearestRestroomMatch? nearestMatch;
    for (final line in _metroLines) {
      final stations = await _metroService.fetchStations(
        cityCode,
        line.code,
      );
      for (final station in stations) {
        if (!station.hasRestroom ||
            station.latitude == null ||
            station.longitude == null) {
          continue;
        }
        final distance = _distanceInMeters(
          coordinate.latitude,
          coordinate.longitude,
          station.latitude!,
          station.longitude!,
        );
        if (nearestMatch == null || distance < nearestMatch.distanceMeters) {
          nearestMatch = _NearestRestroomMatch(
            line: line,
            station: station,
            stations: stations,
            distanceMeters: distance,
          );
        }
      }
    }

    if (!mounted) return;

    if (nearestMatch == null) {
      setState(() {
        _nearestRestroomStationLabel = '当前城市暂无已收录的地铁站卫生间';
      });
      if (showErrors) {
        _showToast('当前城市暂无已收录的地铁站卫生间');
      }
      return;
    }

    final match = nearestMatch;
    final roundedDistance = match.distanceMeters < 1000
        ? '${match.distanceMeters.round()}m'
        : '${(match.distanceMeters / 1000).toStringAsFixed(1)}km';

    setState(() {
      _nearestRestroomStationLabel =
          '最近地铁站卫生间：${match.station.name} · ${match.line.name} · $roundedDistance';
      _subwayLines = [match.line.name];
      _metroStations = match.stations;
      _metroStationsError = null;
      _loadingMetroStations = false;
    });
  }

  Future<void> _toggleLineSelection(String lineName) async {
    setState(() {
      _subwayLines = [lineName];
    });
    final cityCode = _subwayCityCode;
    final line = _findMetroLineByName(lineName);
    if (cityCode != null && line != null) {
      await _loadMetroStations(cityCode: cityCode, lineCode: line.code);
    }
  }

  Color? _parseLineColor(String? colorHex) {
    if (colorHex == null) return null;
    var value = colorHex.trim();
    if (value.isEmpty) return null;
    if (value.startsWith('#')) {
      value = value.substring(1);
    } else if (value.toLowerCase().startsWith('0x')) {
      value = value.substring(2);
    }
    if (value.length == 6) {
      value = 'FF$value';
    }
    if (value.length != 8) return null;
    final intValue = int.tryParse(value, radix: 16);
    if (intValue == null) return null;
    return Color(intValue);
  }

  double _distanceInMeters(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    const earthRadius = 6371000.0;
    final dLat = _degreesToRadians(endLatitude - startLatitude);
    final dLng = _degreesToRadians(endLongitude - startLongitude);
    final startLatRad = _degreesToRadians(startLatitude);
    final endLatRad = _degreesToRadians(endLatitude);
    final a = (math.sin(dLat / 2) * math.sin(dLat / 2)) +
        math.cos(startLatRad) *
            math.cos(endLatRad) *
            (math.sin(dLng / 2) * math.sin(dLng / 2));
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  double _degreesToRadians(double degrees) {
    return degrees * 3.1415926535897932 / 180.0;
  }

  Color _lineLabelColor(Color backgroundColor) {
    const lightText = Color(0xFFFFFFFF);
    const darkText = Color(0xFF111111);
    final lightContrast = _contrastRatio(lightText, backgroundColor);
    final darkContrast = _contrastRatio(darkText, backgroundColor);
    return lightContrast >= darkContrast ? lightText : darkText;
  }

  double _contrastRatio(Color foreground, Color background) {
    final foregroundLuminance = foreground.computeLuminance();
    final backgroundLuminance = background.computeLuminance();
    final maxLum = foregroundLuminance > backgroundLuminance
        ? foregroundLuminance
        : backgroundLuminance;
    final minLum = foregroundLuminance > backgroundLuminance
        ? backgroundLuminance
        : foregroundLuminance;
    return (maxLum + 0.05) / (minLum + 0.05);
  }

  double _clampDouble(double value, double min, double max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  Color _adaptiveChipColor({
    required Color baseColor,
    required bool selected,
  }) {
    final hsl = HSLColor.fromColor(baseColor);
    final lightness = hsl.lightness;
    final saturation = hsl.saturation;
    final targetLightness = selected
        ? (lightness > 0.55 ? 0.18 : _clampDouble(lightness - 0.28, 0.12, 0.30))
        : (lightness > 0.55
            ? _clampDouble(lightness - 0.08, 0.22, 0.72)
            : _clampDouble(lightness + 0.08, 0.22, 0.72));
    final targetSaturation = selected
        ? _clampDouble(saturation * 0.65, 0.08, 0.90)
        : _clampDouble(saturation * 0.92, 0.08, 0.95);
    return hsl
        .withLightness(targetLightness)
        .withSaturation(targetSaturation)
        .toColor();
  }

  MetroLine? _findMetroLineByName(String lineName) {
    for (final line in _metroLines) {
      if (line.name == lineName) {
        return line;
      }
    }
    return null;
  }

  Future<void> _loadMetroStations({
    required String cityCode,
    required String lineCode,
    bool forceRefresh = false,
  }) async {
    setState(() {
      _loadingMetroStations = true;
      _metroStationsError = null;
    });
    try {
      final stations = await _metroService.fetchStations(
        cityCode,
        lineCode,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _metroStations = stations;
        _loadingMetroStations = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingMetroStations = false;
        _metroStationsError = '加载站点失败';
      });
    }
  }

  Future<bool> _ensureLocationPermission({required bool showErrors}) async {
    var status = await Permission.location.status;
    if (status.isDenied || status.isRestricted) {
      status = await Permission.location.request();
    }
    if (status.isPermanentlyDenied) {
      if (showErrors) {
        _showToast(context.l10n.tr('label_location_permission_permanent'));
      }
      return false;
    }
    if (!status.isGranted) {
      if (showErrors) {
        _showToast(context.l10n.tr('label_location_permission_denied'));
      }
      return false;
    }
    return true;
  }

  Future<bool> _ensureLocationReady({required bool showErrors}) async {
    if (!_isLocationPlatformSupported) {
      if (showErrors) {
        _showToast(context.l10n.tr('label_platform_not_supported'));
      }
      return false;
    }
    final allowed = await _ensureLocationPermission(showErrors: showErrors);
    if (!allowed) return false;
    if (_locationInitialized) return true;
    final ok = await _locationPlugin.initialize();
    if (!ok && showErrors) {
      _showToast(context.l10n.tr('label_location_init_failed'));
    }
    _locationInitialized = ok;
    return ok;
  }

  Future<_LocationCoordinate?> _fetchAmapLocation(
      {required bool showErrors}) async {
    if (_isLocating) return null;
    setState(() {
      _isLocating = true;
    });
    try {
      final ready = await _ensureLocationReady(showErrors: showErrors);
      if (!ready) return null;

      final loc = await _locationPlugin.getLocation();
      if (loc == null) {
        if (showErrors) {
          _showToast(context.l10n.tr('label_location_failed'));
        }
        return null;
      }
      final data = loc.toMapForPlatform();
      final dynamic errorCode =
          data['errorCode'] ?? data['error_code'] ?? data['code'];
      final dynamic errorInfo =
          data['errorInfo'] ?? data['error_info'] ?? data['info'];
      if (errorCode is int && errorCode != 0) {
        if (showErrors) {
          final info = errorInfo is String ? errorInfo : null;
          _showToast(
            info != null && info.isNotEmpty
                ? info
                : context.l10n.tr('label_location_failed'),
          );
        }
        return null;
      }

      final dynamic latValue = data['latitude'] ?? data['lat'];
      final dynamic lngValue = data['longitude'] ?? data['lng'] ?? data['lon'];
      final double? lat = (latValue is num) ? latValue.toDouble() : null;
      final double? lng = (lngValue is num) ? lngValue.toDouble() : null;
      if (lat == null || lng == null) {
        if (showErrors) {
          _showToast(context.l10n.tr('label_location_failed'));
        }
        return null;
      }

      final label = _buildAddressText(
        address: data['address'] as String?,
        description: data['description'] as String?,
        poiName: data['poiName'] as String?,
        aoiName: data['aoiName'] as String?,
        street: data['street'] as String?,
        streetNum: data['streetNum'] as String?,
        district: data['district'] as String?,
        city: data['city'] as String?,
        province: data['province'] as String?,
        latitude: lat,
        longitude: lng,
      );

      return _LocationCoordinate(lat, lng, label);
    } catch (_) {
      if (showErrors) {
        _showToast(context.l10n.tr('label_location_failed'));
      }
      return null;
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

  String _buildAddressText({
    String? address,
    String? description,
    String? poiName,
    String? aoiName,
    String? street,
    String? streetNum,
    String? district,
    String? city,
    String? province,
    required double latitude,
    required double longitude,
  }) {
    if (address != null && address.isNotEmpty) {
      return address;
    }
    if (description != null && description.isNotEmpty) {
      return description;
    }
    final poi = (poiName?.isNotEmpty ?? false)
        ? poiName
        : (aoiName?.isNotEmpty ?? false ? aoiName : null);
    final streetText =
        (street?.isNotEmpty ?? false) ? '$street${streetNum ?? ''}' : null;
    final areaText = [province, city, district]
        .where((item) => item != null && item.isNotEmpty)
        .join('');
    final fallback = [
      if (poi != null) poi,
      if (streetText != null) streetText,
      if (areaText.isNotEmpty) areaText,
    ];
    if (fallback.isNotEmpty) {
      return fallback.join(' · ');
    }
    return '${context.l10n.tr('label_latitude')} ${latitude.toStringAsFixed(5)} · '
        '${context.l10n.tr('label_longitude')} ${longitude.toStringAsFixed(5)}';
  }

  void _showToast(String message) {
    showAppToast(
      context,
      message,
      useGlass: AppThemeScope.of(context).useGlassEffect,
    );
  }

  List<String> _extractRestroomSummaryItems(MetroStation station) {
    final summary = station.restroomLocation?.trim();
    if (summary == null || summary.isEmpty) {
      return const <String>[];
    }
    return summary
        .split(RegExp(r'[；;]'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  String _buildRestroomReviewLocationId(
    MetroStation station,
    MetroStationRestroom restroom,
    int index,
  ) {
    if (restroom.id != null) {
      return 'metro_station_restroom_${restroom.id}';
    }
    final cityCode = station.cityCode ?? _subwayCityCode ?? 'unknown_city';
    final lineCode =
        station.lineCode ?? _subwayLines.firstOrNull ?? 'unknown_line';
    return 'metro_station_restroom_${cityCode}_${lineCode}_${station.code}_${index + 1}';
  }

  Future<void> _openRestroomReviewPage(
    BuildContext sheetContext,
    MetroStation station,
    MetroStationRestroom restroom,
    int index,
  ) async {
    final placeName = '${station.name} · ${restroom.locationDesc}';
    final locationId = _buildRestroomReviewLocationId(station, restroom, index);
    Navigator.of(sheetContext).pop();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewPage(
          placeName: placeName,
          locationId: locationId,
        ),
      ),
    );
  }

  Future<_StationRestroomSheetData> _loadStationRestroomSheetData(
    MetroStation station,
    String cityCode,
    String lineCode,
    String stationCode,
  ) async {
    final restrooms = await _metroService.fetchStationRestrooms(
      cityCode,
      lineCode,
      stationCode,
      forceRefresh: true,
    );
    final locationIds = <String>[
      for (var i = 0; i < restrooms.length; i++)
        _buildRestroomReviewLocationId(station, restrooms[i], i),
    ];
    final countsResponse =
        await _reviewService.getLocationReviewCounts(locationIds);
    return _StationRestroomSheetData(
      restrooms: restrooms,
      reviewCounts:
          countsResponse.success ? (countsResponse.data ?? const {}) : const {},
    );
  }

  Future<void> _showStationRestrooms(MetroStation station) async {
    final cityCode = station.cityCode ?? _subwayCityCode;
    final lineCode = station.lineCode ??
        _findMetroLineByName(_subwayLines.firstOrNull ?? '')?.code;
    final stationCode = station.code;
    if (cityCode == null || lineCode == null || stationCode.isEmpty) {
      _showToast('缺少站点信息，无法查看洗手间列表');
      return;
    }

    final future = _loadStationRestroomSheetData(
      station,
      cityCode,
      lineCode,
      stationCode,
    );
    final useGlass = AppThemeScope.of(context).useGlassEffect;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        final body = Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.72,
          ),
          decoration: BoxDecoration(
            color: useGlass
                ? colorScheme.surface.withValues(alpha: 0.72)
                : colorScheme.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(28),
            ),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.25),
            ),
          ),
          child: FutureBuilder<_StationRestroomSheetData>(
            future: future,
            builder: (context, snapshot) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${station.name} · 洗手间列表',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '展示该站已收录的洗手间位置明细。',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '点按卡片可查看该洗手间的评价。',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Expanded(
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        ),
                      ),
                    )
                  else if (snapshot.hasError)
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            '加载洗手间列表失败',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final sheetData = snapshot.data ??
                              const _StationRestroomSheetData();
                          final restrooms = sheetData.restrooms;
                          if (restrooms.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  '当前站点暂无洗手间明细',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            );
                          }
                          return ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                            itemCount: restrooms.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final restroom = restrooms[index];
                              final reviewCount = sheetData.reviewCounts[
                                      _buildRestroomReviewLocationId(
                                    station,
                                    restroom,
                                    index,
                                  )] ??
                                  0;
                              return Card(
                                elevation: 0,
                                color: colorScheme.surfaceContainerHigh,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () => _openRestroomReviewPage(
                                    sheetContext,
                                    station,
                                    restroom,
                                    index,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 28,
                                              height: 28,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: colorScheme
                                                    .primaryContainer,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                '${index + 1}',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: colorScheme
                                                          .onPrimaryContainer,
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                restroom.locationDesc,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodyMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      height: 1.4,
                                                    ),
                                              ),
                                            ),
                                            if ((restroom.zoneTag?.isNotEmpty ??
                                                false))
                                              const SizedBox(width: 8),
                                            if ((restroom.zoneTag?.isNotEmpty ??
                                                false))
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 6,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: colorScheme
                                                      .secondaryContainer,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          999),
                                                ),
                                                child: Text(
                                                  restroom.zoneTag!,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .labelSmall
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: colorScheme
                                                            .onSecondaryContainer,
                                                      ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        if (restroom
                                            .featureTags.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: restroom.featureTags
                                                .map(
                                                  (tag) => Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 10,
                                                      vertical: 6,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: colorScheme
                                                          .surfaceContainerHighest,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        999,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      tag,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .labelSmall
                                                          ?.copyWith(
                                                            color: colorScheme
                                                                .onSurfaceVariant,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                        ],
                                        if (restroom.note != null &&
                                            restroom.note!
                                                .trim()
                                                .isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          Text(
                                            restroom.note!.trim(),
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                  height: 1.45,
                                                ),
                                          ),
                                        ],
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.rate_review_outlined,
                                              size: 16,
                                              color: colorScheme.primary,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              '查看评价',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelMedium
                                                  ?.copyWith(
                                                    color: colorScheme.primary,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: colorScheme
                                                    .primaryContainer,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '$reviewCount',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color: colorScheme
                                                          .onPrimaryContainer,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ),
                                            const Spacer(),
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              size: 18,
                                              color: colorScheme.primary,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        );

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: useGlass
              ? BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: body,
                )
              : body,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedCityCode =
        _metroCities.any((city) => city.code == _subwayCityCode)
            ? _subwayCityCode
            : null;
    final selectedLineName = _subwayLines.isNotEmpty
        ? _subwayLines.first
        : (_metroLines.isNotEmpty ? _metroLines.first.name : '线路');
    final colorScheme = Theme.of(context).colorScheme;
    final selectedLine = _findMetroLineByName(selectedLineName);
    final lineColor =
        _parseLineColor(selectedLine?.colorHex) ?? colorScheme.primary;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _buildNearestStationBar(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _buildMetroHeaderCard(
            selectedCityCode: selectedCityCode,
            selectedLineName: selectedLineName,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Divider(
            height: 1,
            thickness: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: _buildStationsPane(
              lineColor: lineColor,
              selectedLineName: selectedLineName,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMetroHeaderCard({
    required String? selectedCityCode,
    required String selectedLineName,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    MetroLine? selectedLine;
    for (final line in _metroLines) {
      if (line.name == selectedLineName) {
        selectedLine = line;
        break;
      }
    }
    final selectedLineColor = _parseLineColor(selectedLine?.colorHex);
    final targetHeaderColor =
        selectedLineColor ?? colorScheme.secondaryContainer;
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: targetHeaderColor),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (context, animatedColor, _) {
        final headerColor = animatedColor ?? targetHeaderColor;
        final headerTextColor = _lineLabelColor(headerColor);
        final chipBgColor = _adaptiveChipColor(
          baseColor: headerColor,
          selected: false,
        );
        final selectedChipColor = headerTextColor;
        final selectedChipTextColor = headerColor;
        final chipTextColor = _lineLabelColor(chipBgColor);

        return Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: headerColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 40,
                  child: _loadingMetroCities
                      ? const Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _metroCities.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final city = _metroCities[index];
                            final isSelected = city.code == selectedCityCode;
                            return ChoiceChip(
                              label: Text(city.name),
                              selected: isSelected,
                              showCheckmark: false,
                              onSelected: (_) => _onCityChanged(city.code),
                              selectedColor: selectedChipColor,
                              backgroundColor: chipBgColor,
                              labelStyle: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? selectedChipTextColor
                                    : chipTextColor,
                              ),
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedLineName,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: headerTextColor,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _buildLineDetailText(selectedLineName),
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color:
                                      headerTextColor.withValues(alpha: 0.94),
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 46,
                  child: _loadingMetroLines
                      ? const Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _metroLines.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final line = _metroLines[index];
                            final isSelected = _subwayLines.contains(line.name);
                            final selectedBg = selectedChipColor;
                            return ChoiceChip(
                              label: Text(line.name),
                              selected: isSelected,
                              showCheckmark: false,
                              onSelected: (_) =>
                                  _toggleLineSelection(line.name),
                              selectedColor: selectedBg,
                              backgroundColor: chipBgColor,
                              labelStyle: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? selectedChipTextColor
                                    : chipTextColor,
                              ),
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                            );
                          },
                        ),
                ),
                if (_metroSelectorError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _metroSelectorError!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNearestStationBar() {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: _isLocating
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: colorScheme.primary,
                      ),
                    )
                  : Icon(
                      Icons.my_location_rounded,
                      size: 20,
                      color: colorScheme.onPrimaryContainer,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _nearestRestroomStationLabel ??
                  (_currentLocationLabel == null
                      ? '定位后自动寻找最近的地铁站卫生间'
                      : '正在根据当前位置寻找最近的地铁站卫生间'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: _currentLocationLabel ?? context.l10n.tr('label_refresh'),
            child: IconButton.filledTonal(
              onPressed: _isLocating
                  ? null
                  : () => _refreshCurrentLocation(showErrors: true),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
        ],
      ),
    );
  }

  String _buildLineDetailText(String selectedLineName) {
    if (_metroStations.isNotEmpty) {
      final sortedStations = [..._metroStations]..sort((a, b) {
          final aSeq = a.sequenceIndex;
          final bSeq = b.sequenceIndex;
          if (aSeq != bSeq) return aSeq.compareTo(bSeq);
          return a.name.compareTo(b.name);
        });
      final startStation = sortedStations.first.name;
      final endStation = sortedStations.last.name;
      final stationCount = sortedStations.length;
      if (startStation.isNotEmpty && endStation.isNotEmpty) {
        if (startStation == endStation) {
          return '$startStation · 共$stationCount站';
        }
        return '$startStation → $endStation · 共$stationCount站';
      }
    }

    final city = _subwayCityName ?? '当前城市';
    if (_metroLines.isEmpty) {
      return '$city · 暂无线路信息';
    }
    return '$city · $selectedLineName';
  }

  Widget _buildStationsPane({
    required Color lineColor,
    required String selectedLineName,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        if (_loadingMetroStations || _loadingMetroLines)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (_metroStationsError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _metroStationsError!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                IconButton(
                  onPressed: () {
                    final cityCode = _subwayCityCode;
                    final line = _findMetroLineByName(selectedLineName);
                    if (cityCode != null && line != null) {
                      _loadMetroStations(
                        cityCode: cityCode,
                        lineCode: line.code,
                        forceRefresh: true,
                      );
                    }
                  },
                  icon: const Icon(Icons.refresh),
                  tooltip: context.l10n.tr('label_retry'),
                ),
              ],
            ),
          )
        else if (_metroStations.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: Text(
                '暂无站点',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
          )
        else
          _buildStationTimeline(
            lineColor: lineColor,
            dividerColor: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
      ],
    );
  }

  Widget _buildStationTimeline({
    required Color lineColor,
    required Color dividerColor,
  }) {
    final items = <Widget>[];
    for (var i = 0; i < _metroStations.length; i++) {
      final station = _metroStations[i];
      items.add(
        _buildStationStepItem(
          station: station,
          stationNumber:
              station.sequenceIndex > 0 ? station.sequenceIndex : i + 1,
          isLast: i == _metroStations.length - 1,
          lineColor: lineColor,
        ),
      );
      if (i != _metroStations.length - 1) {
        items.add(
          Padding(
            padding: const EdgeInsets.only(left: 26, right: 4),
            child: Divider(
              height: 1,
              thickness: 1,
              color: dividerColor,
            ),
          ),
        );
      }
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 2, 0, 12),
      child: Column(children: items),
    );
  }

  Widget _buildStationStepItem({
    required MetroStation station,
    required int stationNumber,
    required bool isLast,
    required Color lineColor,
  }) {
    final theme = Theme.of(context);
    final restroomSummaries = _extractRestroomSummaryItems(station);
    final primaryRestroomLocation =
        restroomSummaries.isNotEmpty ? restroomSummaries.first : null;
    final additionalRestroomCount =
        restroomSummaries.length > 1 ? restroomSummaries.length - 1 : 0;
    final shouldShowListAction = station.hasRestroom &&
        (additionalRestroomCount > 0 || primaryRestroomLocation == null);
    final markerColor =
        station.hasRestroom ? lineColor : lineColor.withValues(alpha: 0.55);
    final markerTextColor = _lineLabelColor(lineColor.withValues(alpha: 1));
    final connectorColor = lineColor.withValues(alpha: 0.30);
    const markerSize = 24.0;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: markerSize,
                  height: markerSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: markerColor,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$stationNumber',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: stationNumber >= 100 ? 9 : 10,
                      fontWeight: FontWeight.w700,
                      color: markerTextColor,
                      height: 1.0,
                    ),
                  ),
                ),
                if (!isLast) ...[
                  const SizedBox(height: 4),
                  Expanded(
                    child: Container(
                      width: 3,
                      color: connectorColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          station.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                        if (primaryRestroomLocation != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 1.5),
                                child: Icon(
                                  Icons.location_on_rounded,
                                  size: 14,
                                  color: lineColor.withValues(alpha: 0.92),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  primaryRestroomLocation,
                                  softWrap: true,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: theme.colorScheme.onSurfaceVariant,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (shouldShowListAction) const SizedBox(width: 12),
                  if (shouldShowListAction)
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _showStationRestrooms(station),
                        child: Ink(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer
                                .withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant
                                  .withValues(alpha: 0.22),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.wc,
                                size: 15,
                                color: theme.colorScheme.onSecondaryContainer,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                additionalRestroomCount > 0
                                    ? '另有 $additionalRestroomCount 处'
                                    : '查看列表',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSecondaryContainer,
                                ),
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: theme.colorScheme.onSecondaryContainer,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (station.hasRestroom && !shouldShowListAction)
                    const SizedBox(width: 8),
                  if (station.hasRestroom && !shouldShowListAction)
                    Icon(
                      Icons.wc,
                      size: 16,
                      color: lineColor,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationCoordinate {
  const _LocationCoordinate(this.latitude, this.longitude, this.label);

  final double latitude;
  final double longitude;
  final String? label;
}

class _NearestRestroomMatch {
  const _NearestRestroomMatch({
    required this.line,
    required this.station,
    required this.stations,
    required this.distanceMeters,
  });

  final MetroLine line;
  final MetroStation station;
  final List<MetroStation> stations;
  final double distanceMeters;
}

class _StationRestroomSheetData {
  const _StationRestroomSheetData({
    this.restrooms = const <MetroStationRestroom>[],
    this.reviewCounts = const <String, int>{},
  });

  final List<MetroStationRestroom> restrooms;
  final Map<String, int> reviewCounts;
}
