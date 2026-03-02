import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:fl_amap/fl_amap.dart' as fl;
import '../main.dart';
import '../models/models.dart';
import '../services/metro_service.dart';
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
        final directionBgColor = chipBgColor;
        final chipTextColor = _lineLabelColor(chipBgColor);
        final directionTextColor = chipTextColor;

        return Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: headerColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 44,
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
                                vertical: 10,
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 14),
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
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: headerTextColor,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _buildLineDetailText(selectedLineName),
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(
                                  color:
                                      headerTextColor.withValues(alpha: 0.94),
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Tooltip(
                      message: _currentLocationLabel ??
                          context.l10n.tr('label_refresh'),
                      child: Container(
                        decoration: BoxDecoration(
                          color: directionBgColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: _isLocating
                              ? null
                              : () => _refreshCurrentLocation(showErrors: true),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: _isLocating
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: directionTextColor,
                                    ),
                                  )
                                : Icon(
                                    Icons.my_location_rounded,
                                    size: 20,
                                    color: directionTextColor,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 52,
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
                                vertical: 10,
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
    final restroomLocation = station.restroomLocation?.trim();
    final hasRestroomLocation =
        restroomLocation != null && restroomLocation.isNotEmpty;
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: hasRestroomLocation ? 2 : 1,
                    child: Text(
                      station.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  ),
                  if (hasRestroomLocation) const SizedBox(width: 12),
                  if (hasRestroomLocation)
                    Expanded(
                      flex: 3,
                      child: Text(
                        restroomLocation,
                        softWrap: true,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ),
                  if (station.hasRestroom) const SizedBox(width: 8),
                  if (station.hasRestroom)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.wc,
                        size: 16,
                        color: lineColor,
                      ),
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
