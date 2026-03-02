import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:amap_map/amap_map.dart';
import 'package:x_amap_base/x_amap_base.dart';
import 'package:fl_amap/fl_amap.dart' as fl;
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import '../main.dart';
import '../models/metro_models.dart';
import '../services/metro_service.dart';
import '../services/review_service.dart';
import '../widgets/m3_rating_bar.dart';
import '../widgets/app_toast.dart';
import '../l10n/app_localizations.dart';
import 'review_page.dart';

enum PublishToiletType {
  publicToilet,
  subwayToilet,
}

Future<PublishToiletType?> showPublishTypePicker(BuildContext context) {
  final colorScheme = Theme.of(context).colorScheme;
  final useGlass = AppThemeScope.of(context).useGlassEffect;
  return showModalBottomSheet<PublishToiletType>(
    context: context,
    backgroundColor: Colors.transparent,
    useSafeArea: true,
    builder: (context) {
      final panel = Container(
        decoration: BoxDecoration(
          color: useGlass
              ? colorScheme.surface.withValues(alpha: 0.55)
              : colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: useGlass
              ? Border(
                  top: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                )
              : null,
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: useGlass
                        ? colorScheme.outlineVariant.withValues(alpha: 0.8)
                        : colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '选择发布类型',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                '请选择你要发布的洗手间类型。',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 18),
              _PublishTypeOptionTile(
                icon: Icons.wc_rounded,
                title: '公共卫生间',
                subtitle: '发布普通公共卫生间的位置、设施和评价',
                onTap: () => Navigator.pop(
                  context,
                  PublishToiletType.publicToilet,
                ),
              ),
              const SizedBox(height: 12),
              _PublishTypeOptionTile(
                icon: Icons.subway_rounded,
                title: '地铁站卫生间',
                subtitle: '发布地铁站内的厕所位置与辅助信息',
                onTap: () => Navigator.pop(
                  context,
                  PublishToiletType.subwayToilet,
                ),
              ),
            ],
          ),
        ),
      );
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: useGlass
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: panel,
              )
            : panel,
      );
    },
  );
}

class PublishPage extends StatefulWidget {
  const PublishPage({super.key});

  @override
  State<PublishPage> createState() => _PublishPageState();
}

class _PublishPageState extends State<PublishPage> {
  static const List<_FacilityOption> _facilityOptions = [
    _FacilityOption('有纸巾', Icons.description_outlined),
    _FacilityOption('有热水', Icons.water_drop_outlined),
    _FacilityOption('母婴室', Icons.child_care_outlined),
    _FacilityOption('免费', Icons.money_off_outlined),
  ];

  final List<String> _selectedFacilities = ['有纸巾', '有热水'];
  double _rating = 0;
  final List<XFile> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();
  final int _maxImages = 5;
  final TextEditingController _descriptionController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _descriptionFocusNode = FocusNode();
  final GlobalKey _descriptionKey = GlobalKey();
  final GlobalKey _submitKey = GlobalKey();
  bool _selectAllPressed = false;
  bool _isLocating = false;
  String _currentAddress = '上海市';
  double? _currentLatitude;
  double? _currentLongitude;
  AMapController? _mapController;
  final fl.FlAMapLocation _locationPlugin = fl.FlAMapLocation();
  bool _locationInitialized = false;
  DateTime? _lastLocationAt;

  static const double _defaultLatitude = 31.230416;
  static const double _defaultLongitude = 121.473701;
  static const double _defaultZoom = 16.0;

  bool get _isLocationPlatformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _ensureLocationPermission(showErrors: false);
    _descriptionFocusNode.addListener(_handleDescriptionFocus);
    // 打开发布页后自动获取当前位置（默认静默）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _getCurrentLocation(showErrors: false);
      }
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _descriptionFocusNode.removeListener(_handleDescriptionFocus);
    _descriptionFocusNode.dispose();
    _scrollController.dispose();
    _locationPlugin.dispose();
    super.dispose();
  }

  void _handleDescriptionFocus() {
    if (!_descriptionFocusNode.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // 等键盘弹出后再滚动到提交按钮附近
      await Future.delayed(const Duration(milliseconds: 140));
      if (!mounted) return;
      final targetContext = _submitKey.currentContext;
      if (targetContext == null) return;
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        alignment: 1.0,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final useGlass = AppThemeScope.of(context).useGlassEffect;
    final body = _buildBody(context, colorScheme, useGlass);
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Colors.transparent,
      body: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: useGlass
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: body,
              )
            : body,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ColorScheme colorScheme,
    bool useGlass,
  ) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: BoxDecoration(
        color: useGlass
            ? colorScheme.surface.withOpacity(0.55)
            : colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: useGlass
            ? Border(
                top: BorderSide(
                  color: colorScheme.outlineVariant.withOpacity(0.4),
                ),
              )
            : null,
      ),
      child: Column(
        children: [
          AppBar(
            elevation: 0,
            backgroundColor: useGlass
                ? colorScheme.surface.withOpacity(0.7)
                : colorScheme.surface,
            title: Text(context.l10n.tr('title_publish')),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.only(bottom: 24 + bottomInset),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPhotoSection(),
                    _buildSectionDivider(context),
                    _buildLocationSection(),
                    _buildSectionDivider(context),
                    _buildFacilitiesSection(),
                    _buildSectionDivider(context),
                    _buildRatingSection(),
                    _buildSectionDivider(context),
                    _buildDescriptionSection(),
                    const SizedBox(height: 40),
                    KeyedSubtree(
                      key: _submitKey,
                      child: _buildSubmitButton(),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionDivider(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Divider(
        height: 1,
        thickness: 1,
        color: colorScheme.outlineVariant.withOpacity(0.6),
      ),
    );
  }

  Widget _buildInnerDivider(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Divider(
      height: 1,
      thickness: 1,
      color: colorScheme.outlineVariant.withOpacity(0.55),
    );
  }

  Widget _buildPhotoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              context.l10n.tr('label_publish_photos'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Builder(
              builder: (context) => Text(
                '${_selectedImages.length}/$_maxImages',
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildInnerDivider(context),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              if (_selectedImages.length < _maxImages) _buildAddPhotoCard(),
              ..._selectedImages.asMap().entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: _buildPhotoCard(entry.value, entry.key),
                );
              }).toList(),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showImageSourceDialog() async {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: Icon(Icons.camera_alt, color: colorScheme.primary),
                title: Text(context.l10n.tr('label_take_photo')),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library, color: colorScheme.primary),
                title: Text(context.l10n.tr('label_pick_from_gallery')),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null && _selectedImages.length < _maxImages) {
        setState(() {
          _selectedImages.add(image);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${context.l10n.tr('label_pick_image_failed')}: $e',
            ),
          ),
        );
      }
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  Widget _buildAddPhotoCard() {
    return Builder(
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        return GestureDetector(
          onTap: _showImageSourceDialog,
          child: Container(
            width: 120,
            decoration: BoxDecoration(
              border: Border.all(
                color: colorScheme.primary,
                width: 2,
                style: BorderStyle.solid,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 40,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n.tr('label_add_photos'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPhotoCard(XFile image, int index) {
    return Builder(
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        return Stack(
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: colorScheme.surfaceVariant,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(image.path),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: () => _removeImage(index),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: colorScheme.scrim.withOpacity(0.6),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLocationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.tr('label_location'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Builder(
          builder: (context) {
            final colorScheme = Theme.of(context).colorScheme;
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: 160,
                    child: ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(12)),
                      child: Stack(
                        children: [
                          AMapWidget(
                            onMapCreated: (controller) {
                              _mapController = controller;
                            },
                            mapType: isDark ? MapType.night : MapType.normal,
                            initialCameraPosition: const CameraPosition(
                              target:
                                  LatLng(_defaultLatitude, _defaultLongitude),
                              zoom: _defaultZoom,
                            ),
                            gestureRecognizers: {
                              Factory<OneSequenceGestureRecognizer>(
                                () => EagerGestureRecognizer(),
                              ),
                            },
                          ),
                          if (_currentLatitude != null &&
                              _currentLongitude != null)
                            Center(
                              child: Icon(
                                Icons.location_on,
                                size: 50,
                                color: colorScheme.primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  _buildInnerDivider(context),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.tr('label_current_location'),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _currentAddress,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: _isLocating ? null : _getCurrentLocation,
                          icon: _isLocating
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colorScheme.primary,
                                  ),
                                )
                              : Icon(
                                  Icons.my_location,
                                  color: colorScheme.primary,
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _getCurrentLocation({bool showErrors = true}) async {
    setState(() {
      _isLocating = true;
    });

    try {
      if (_currentLatitude != null &&
          _currentLongitude != null &&
          _isLocationFresh()) {
        _moveCameraTo(LatLng(_currentLatitude!, _currentLongitude!), zoom: 16);
        return;
      }

      final target = await _fetchAmapLocation(showErrors: showErrors);
      if (target == null) return;
      _moveCameraTo(target, zoom: 16);
    } catch (e) {
      if (showErrors) _showToast(context.l10n.tr('label_location_failed'));
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

  void _showToast(String message) {
    if (!mounted) return;
    showAppToast(context, message);
  }

  Future<bool> _ensureLocationPermission({required bool showErrors}) async {
    final serviceStatus = await Permission.location.serviceStatus;
    if (!serviceStatus.isEnabled) {
      if (showErrors) _showToast(context.l10n.tr('label_location_service_off'));
      return false;
    }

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

  Future<LatLng?> _fetchAmapLocation({required bool showErrors}) async {
    final ready = await _ensureLocationReady(showErrors: showErrors);
    if (!ready) return null;

    final loc = await _locationPlugin.getLocation();
    if (loc == null) {
      if (showErrors) _showToast(context.l10n.tr('label_location_failed'));
      return null;
    }
    final data = loc.toMapForPlatform();
    debugPrint(data.toString());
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
    final String? address = data['address'] as String?;
    final String? description = data['description'] as String?;
    final String? poiName = data['poiName'] as String?;
    final String? aoiName = data['aoiName'] as String?;
    final String? street = data['street'] as String?;
    final String? streetNum = data['streetNum'] as String?;
    final String? district = data['district'] as String?;
    final String? city = data['city'] as String?;
    final String? province = data['province'] as String?;
    final double? lat = (latValue is num) ? latValue.toDouble() : null;
    final double? lng = (lngValue is num) ? lngValue.toDouble() : null;
    if (lat == null || lng == null) {
      if (showErrors) _showToast(context.l10n.tr('label_location_failed'));
      return null;
    }

    if (mounted) {
      setState(() {
        _currentLatitude = lat;
        _currentLongitude = lng;
        _currentAddress = _buildAddressText(
          address: address,
          description: description,
          poiName: poiName,
          aoiName: aoiName,
          street: street,
          streetNum: streetNum,
          district: district,
          city: city,
          province: province,
          latitude: lat,
          longitude: lng,
        );
        _lastLocationAt = DateTime.now();
      });
    }

    return LatLng(lat, lng);
  }

  bool _isLocationFresh() {
    final last = _lastLocationAt;
    if (last == null) return false;
    return DateTime.now().difference(last) < const Duration(seconds: 5);
  }

  void _moveCameraTo(LatLng target, {double? zoom}) {
    final update = zoom == null
        ? CameraUpdate.newLatLng(target)
        : CameraUpdate.newLatLngZoom(target, zoom);
    _mapController?.moveCamera(update, animated: true);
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
        .whereType<String>()
        .where((item) => item.isNotEmpty)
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

  Widget _buildFacilitiesSection() {
    final allSelected = _selectedFacilities.length == _facilityOptions.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              context.l10n.tr('label_facilities'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Builder(
              builder: (context) => _buildSelectAllButton(context, allSelected),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildInnerDivider(context),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _facilityOptions
              .map((item) => _buildFacilityChip(item.label, item.icon))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildSelectAllButton(BuildContext context, bool allSelected) {
    final colorScheme = Theme.of(context).colorScheme;
    final label = allSelected
        ? context.l10n.tr('label_clear_all')
        : context.l10n.tr('label_select_all');
    final backgroundColor =
        allSelected ? colorScheme.primaryContainer : colorScheme.surface;
    final borderColor = allSelected
        ? colorScheme.primary.withOpacity(0.6)
        : colorScheme.outline;
    final textColor =
        allSelected ? colorScheme.onPrimaryContainer : colorScheme.primary;

    return AnimatedScale(
      scale: _selectAllPressed ? 0.92 : 1.0,
      duration: Duration(milliseconds: _selectAllPressed ? 80 : 280),
      curve: _selectAllPressed ? Curves.easeOutCubic : Curves.elasticOut,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: borderColor),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTapDown: (_) {
              setState(() {
                _selectAllPressed = true;
              });
            },
            onTapCancel: () {
              setState(() {
                _selectAllPressed = false;
              });
            },
            onTapUp: (_) {
              setState(() {
                _selectAllPressed = false;
              });
            },
            onTap: () {
              setState(() {
                if (allSelected) {
                  _selectedFacilities.clear();
                } else {
                  _selectedFacilities
                    ..clear()
                    ..addAll(_facilityOptions.map((e) => e.label));
                }
              });
            },
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFacilityChip(String label, IconData icon) {
    return Builder(
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        final isSelected = _selectedFacilities.contains(label);
        final displayLabel = _facilityLabel(label);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedFacilities.remove(label);
                  } else {
                    _selectedFacilities.add(label);
                  }
                });
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.secondaryContainer
                      : colorScheme.surface,
                  border: Border.all(
                    color: isSelected
                        ? colorScheme.secondary
                        : colorScheme.outline,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 18,
                      color: isSelected
                          ? colorScheme.onSecondaryContainer
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      displayLabel,
                      style: TextStyle(
                        fontSize: 14,
                        color: isSelected
                            ? colorScheme.onSecondaryContainer
                            : colorScheme.onSurface,
                        fontWeight:
                            isSelected ? FontWeight.w500 : FontWeight.normal,
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.check,
                        size: 16,
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _facilityLabel(String label) {
    switch (label) {
      case '有纸巾':
        return context.l10n.tr('preset_tissue');
      case '有热水':
        return context.l10n.tr('preset_hot_water');
      case '母婴室':
        return context.l10n.tr('preset_mother');
      case '免费':
        return context.l10n.tr('preset_free');
      default:
        return label;
    }
  }

  Widget _buildRatingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.tr('label_overall_rating'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        _buildInnerDivider(context),
        const SizedBox(height: 12),
        M3RatingBar(
          value: _rating,
          onChanged: (value) {
            setState(() {
              _rating = value;
            });
          },
          itemSize: 36,
          allowHalf: true,
        ),
      ],
    );
  }

  Widget _buildDescriptionSection() {
    return Column(
      key: _descriptionKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.tr('label_description'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        _buildInnerDivider(context),
        const SizedBox(height: 12),
        Builder(
          builder: (context) {
            final colorScheme = Theme.of(context).colorScheme;
            return Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colorScheme.outline),
              ),
              child: TextField(
                controller: _descriptionController,
                focusNode: _descriptionFocusNode,
                maxLines: 5,
                maxLength: 200,
                decoration: InputDecoration(
                  hintText: context.l10n.tr('label_description_hint'),
                  hintStyle: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(16),
                  counterStyle: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                scrollPadding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                ),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: colorScheme.onSurface,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return Builder(
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        return SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            child: Text(
              context.l10n.tr('label_submit_review'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FacilityOption {
  const _FacilityOption(this.label, this.icon);

  final String label;
  final IconData icon;
}

class SubwayPublishPlaceholderPage extends StatefulWidget {
  const SubwayPublishPlaceholderPage({super.key});

  @override
  State<SubwayPublishPlaceholderPage> createState() =>
      _SubwayPublishPlaceholderPageState();
}

class _SubwayPublishPlaceholderPageState
    extends State<SubwayPublishPlaceholderPage> {
  static const List<String> _zoneOptions = [
    '站厅层',
    '站台层',
    '换乘通道',
    '出入口附近',
  ];

  static const List<String> _tagOptions = [
    '免费',
    '无障碍',
    '母婴台',
    '纸巾稳定',
    '高峰排队',
    '站内可达',
  ];

  final MetroService _metroService = MetroService();
  final ReviewService _reviewService = ReviewService();
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _positionController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final Map<String, XFile?> _selectedImages = {
    'entrance': null,
    'sign': null,
    'extra': null,
  };

  List<MetroCity> _metroCities = [];
  List<MetroLine> _metroLines = [];
  List<MetroStation> _metroStations = [];
  bool _loadingMetroCities = true;
  bool _loadingMetroLines = false;
  bool _loadingMetroStations = false;
  bool _loadingStationRestrooms = false;
  bool _isSubmitting = false;
  String? _metroLoadError;
  String? _stationRestroomsError;
  String? _selectedCityCode;
  String? _selectedLineCode;
  String? _selectedStationCode;
  String _selectedZone = _zoneOptions.first;
  final Set<String> _selectedTags = {'免费', '站内可达'};
  List<MetroStationRestroom> _stationRestrooms = [];
  Map<String, int> _stationRestroomReviewCounts = {};

  MetroCity? get _selectedCity {
    for (final city in _metroCities) {
      if (city.code == _selectedCityCode) return city;
    }
    return null;
  }

  MetroLine? get _selectedLine {
    for (final line in _metroLines) {
      if (line.code == _selectedLineCode) return line;
    }
    return null;
  }

  MetroStation? get _selectedStation {
    for (final station in _metroStations) {
      if (station.code == _selectedStationCode) return station;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadMetroCities();
  }

  @override
  void dispose() {
    _positionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _showToast(String message) {
    showAppToast(
      context,
      message,
      useGlass: AppThemeScope.of(context).useGlassEffect,
    );
  }

  Future<void> _loadMetroCities() async {
    setState(() {
      _loadingMetroCities = true;
      _metroLoadError = null;
    });
    try {
      final cities = await _metroService.fetchCities(forceRefresh: true);
      if (!mounted) return;
      final firstCity = cities.isNotEmpty ? cities.first : null;
      setState(() {
        _metroCities = cities;
        _selectedCityCode = firstCity?.code;
        _metroLines = [];
        _metroStations = [];
        _stationRestrooms = [];
        _selectedLineCode = null;
        _selectedStationCode = null;
        _loadingMetroCities = false;
        _stationRestroomsError = null;
      });
      if (firstCity != null) {
        await _loadMetroLines(firstCity.code);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingMetroCities = false;
        _metroLoadError = '加载城市失败，请检查后端服务';
      });
    }
  }

  Future<void> _loadMetroLines(String cityCode) async {
    setState(() {
      _loadingMetroLines = true;
      _metroLoadError = null;
      _metroLines = [];
      _metroStations = [];
      _stationRestrooms = [];
      _selectedLineCode = null;
      _selectedStationCode = null;
      _stationRestroomsError = null;
    });
    try {
      final lines = await _metroService.fetchLines(
        cityCode,
        forceRefresh: true,
      );
      if (!mounted) return;
      final firstLine = lines.isNotEmpty ? lines.first : null;
      setState(() {
        _metroLines = lines;
        _selectedLineCode = firstLine?.code;
        _loadingMetroLines = false;
      });
      if (firstLine != null) {
        await _loadMetroStations(cityCode, firstLine.code);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingMetroLines = false;
        _metroLoadError = '加载线路失败，请检查后端服务';
      });
    }
  }

  Future<void> _loadMetroStations(String cityCode, String lineCode) async {
    setState(() {
      _loadingMetroStations = true;
      _metroLoadError = null;
      _metroStations = [];
      _stationRestrooms = [];
      _selectedStationCode = null;
      _stationRestroomsError = null;
    });
    try {
      final stations = await _metroService.fetchStations(
        cityCode,
        lineCode,
        forceRefresh: true,
      );
      if (!mounted) return;
      final firstStation = stations.isNotEmpty ? stations.first : null;
      setState(() {
        _metroStations = stations;
        _selectedStationCode = firstStation?.code;
        _loadingMetroStations = false;
      });
      if (firstStation != null) {
        await _loadStationRestrooms(
          cityCode: cityCode,
          lineCode: lineCode,
          stationCode: firstStation.code,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingMetroStations = false;
        _metroLoadError = '加载站点失败，请检查后端服务';
      });
    }
  }

  Future<void> _onCityChanged(String? cityCode) async {
    if (cityCode == null || cityCode == _selectedCityCode) return;
    setState(() {
      _selectedCityCode = cityCode;
    });
    await _loadMetroLines(cityCode);
  }

  Future<void> _onLineChanged(String? lineCode) async {
    final cityCode = _selectedCityCode;
    if (lineCode == null || lineCode == _selectedLineCode || cityCode == null) {
      return;
    }
    setState(() {
      _selectedLineCode = lineCode;
    });
    await _loadMetroStations(cityCode, lineCode);
  }

  void _onStationChanged(String? stationCode) {
    if (stationCode == null || stationCode == _selectedStationCode) return;
    setState(() {
      _selectedStationCode = stationCode;
    });
    final cityCode = _selectedCityCode;
    final lineCode = _selectedLineCode;
    if (cityCode != null && lineCode != null) {
      _loadStationRestrooms(
        cityCode: cityCode,
        lineCode: lineCode,
        stationCode: stationCode,
      );
    }
  }

  Future<void> _loadStationRestrooms({
    required String cityCode,
    required String lineCode,
    required String stationCode,
  }) async {
    setState(() {
      _loadingStationRestrooms = true;
      _stationRestroomsError = null;
      _stationRestrooms = [];
      _stationRestroomReviewCounts = {};
    });
    try {
      final restrooms = await _metroService.fetchStationRestrooms(
        cityCode,
        lineCode,
        stationCode,
        forceRefresh: true,
      );
      final reviewCounts = await _loadStationRestroomReviewCounts(
        cityCode: cityCode,
        lineCode: lineCode,
        stationCode: stationCode,
        restrooms: restrooms,
      );
      if (!mounted) return;
      setState(() {
        _stationRestrooms = restrooms;
        _stationRestroomReviewCounts = reviewCounts;
        _loadingStationRestrooms = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingStationRestrooms = false;
        _stationRestroomsError = '加载该站洗手间列表失败';
      });
    }
  }

  Future<Map<String, int>> _loadStationRestroomReviewCounts({
    required String cityCode,
    required String lineCode,
    required String stationCode,
    required List<MetroStationRestroom> restrooms,
  }) async {
    if (restrooms.isEmpty) {
      return const <String, int>{};
    }
    final locationIds = <String>[
      for (var i = 0; i < restrooms.length; i++)
        _buildRestroomReviewLocationId(
          cityCode: cityCode,
          lineCode: lineCode,
          stationCode: stationCode,
          restroom: restrooms[i],
          index: i,
        ),
    ];
    final response = await _reviewService.getLocationReviewCounts(locationIds);
    return response.success
        ? (response.data ?? const <String, int>{})
        : const <String, int>{};
  }

  String _buildRestroomReviewLocationId({
    required String cityCode,
    required String lineCode,
    required String stationCode,
    required MetroStationRestroom restroom,
    required int index,
  }) {
    if (restroom.id != null) {
      return 'metro_station_restroom_${restroom.id}';
    }
    return 'metro_station_restroom_${cityCode}_${lineCode}_${stationCode}_${index + 1}';
  }

  Future<void> _openStationRestroomReviewPage(
    MetroStationRestroom restroom,
    int index,
  ) async {
    final cityCode = _selectedCityCode;
    final lineCode = _selectedLineCode;
    final stationCode = _selectedStationCode;
    final stationName = _selectedStation?.name ?? restroom.stationName ?? '地铁站';
    if (cityCode == null || lineCode == null || stationCode == null) {
      _showToast('请先选择站点');
      return;
    }
    final locationId = _buildRestroomReviewLocationId(
      cityCode: cityCode,
      lineCode: lineCode,
      stationCode: stationCode,
      restroom: restroom,
      index: index,
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewPage(
          placeName: '$stationName · ${restroom.locationDesc}',
          locationId: locationId,
        ),
      ),
    );
  }

  Future<void> _retryMetroData() async {
    if (_selectedCityCode == null && _metroCities.isEmpty) {
      await _loadMetroCities();
      return;
    }
    final cityCode = _selectedCityCode;
    if (cityCode == null) return;
    if (_selectedLineCode == null && _metroLines.isEmpty) {
      await _loadMetroLines(cityCode);
      return;
    }
    final lineCode = _selectedLineCode;
    if (lineCode == null) return;
    await _loadMetroStations(cityCode, lineCode);
  }

  Future<void> _pickImageForSlot(String slot) async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (!mounted || image == null) return;
      setState(() {
        _selectedImages[slot] = image;
      });
    } catch (e) {
      if (!mounted) return;
      _showToast('选择图片失败: $e');
    }
  }

  Future<void> _submitDraft() async {
    final cityCode = _selectedCityCode;
    final lineCode = _selectedLineCode;
    final stationCode = _selectedStationCode;
    if (cityCode == null || lineCode == null || stationCode == null) {
      _showToast('请先选择城市、线路和站点');
      return;
    }
    if (_positionController.text.trim().isEmpty) {
      _showToast('请先填写洗手间位置说明');
      return;
    }
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
    });
    try {
      final created = await _metroService.createStationRestroom(
        cityCode: cityCode,
        lineCode: lineCode,
        stationCode: stationCode,
        zoneTag: _selectedZone,
        locationDesc: _positionController.text.trim(),
        note: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        featureTags: _selectedTags.toList(),
      );
      if (!mounted) return;
      _showToast(
        created.reviewStatus == 'APPROVED' ? '已提交成功，已直接发布' : '已提交成功',
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showToast('提交失败: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  String _restroomLocationHint() {
    final stationHint = _selectedStation?.restroomLocation?.trim();
    if (stationHint != null && stationHint.isNotEmpty) {
      return stationHint;
    }
    return '例如：A口安检后右转约20米，客服中心旁；或 2号站台车尾电梯后侧。';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final useGlass = AppThemeScope.of(context).useGlassEffect;
    final body = Container(
      decoration: BoxDecoration(
        color: useGlass
            ? colorScheme.surface.withValues(alpha: 0.55)
            : colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: useGlass
            ? Border(
                top: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
              )
            : null,
      ),
      child: Column(
        children: [
          AppBar(
            elevation: 0,
            backgroundColor: useGlass
                ? colorScheme.surface.withValues(alpha: 0.7)
                : colorScheme.surface,
            title: const Text('发布地铁站卫生间'),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeroCard(context),
                  const SizedBox(height: 16),
                  _buildSectionCard(
                    context: context,
                    title: '地铁信息',
                    subtitle: '先锁定城市、线路和站点。下面提交的是当前站点下的一个洗手间点位。',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildDropdownField<String>(
                                context,
                                label: '城市',
                                icon: Icons.location_city_rounded,
                                value: _selectedCityCode,
                                hintText:
                                    _loadingMetroCities ? '加载中...' : '请选择城市',
                                isLoading: _loadingMetroCities,
                                items: _metroCities
                                    .map(
                                      (city) => DropdownMenuItem<String>(
                                        value: city.code,
                                        child: Text(city.name),
                                      ),
                                    )
                                    .toList(),
                                onChanged: _onCityChanged,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildDropdownField<String>(
                                context,
                                label: '线路',
                                icon: Icons.route_rounded,
                                value: _selectedLineCode,
                                hintText:
                                    _loadingMetroLines ? '加载中...' : '请选择线路',
                                isLoading: _loadingMetroLines,
                                items: _metroLines
                                    .map(
                                      (line) => DropdownMenuItem<String>(
                                        value: line.code,
                                        child: Text(line.name),
                                      ),
                                    )
                                    .toList(),
                                onChanged:
                                    _metroLines.isEmpty ? null : _onLineChanged,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildDropdownField<String>(
                          context,
                          label: '站点',
                          icon: Icons.subway_rounded,
                          value: _selectedStationCode,
                          hintText: _loadingMetroStations ? '加载中...' : '请选择站点',
                          isLoading: _loadingMetroStations,
                          items: _metroStations
                              .map(
                                (station) => DropdownMenuItem<String>(
                                  value: station.code,
                                  child: Text(station.name),
                                ),
                              )
                              .toList(),
                          onChanged:
                              _metroStations.isEmpty ? null : _onStationChanged,
                        ),
                        if (_metroLoadError != null) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _metroLoadError!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: colorScheme.error,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _retryMetroData,
                                icon: const Icon(Icons.refresh, size: 16),
                                label: const Text('重试'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSectionCard(
                    context: context,
                    title: '该站已收录洗手间',
                    subtitle: '用于避免重复录入。每次提交只新增 1 个洗手间；如站内有多个，请分别提交。',
                    child: _buildExistingRestroomsSection(context),
                  ),
                  const SizedBox(height: 16),
                  _buildSectionCard(
                    context: context,
                    title: '洗手间位置',
                    subtitle: '请填写当前这一个洗手间点位的楼层和相对位置。',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _zoneOptions.map((zone) {
                            return ChoiceChip(
                              label: Text(zone),
                              selected: _selectedZone == zone,
                              showCheckmark: false,
                              onSelected: (_) {
                                setState(() {
                                  _selectedZone = zone;
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        _buildTextAreaField(
                          context,
                          label: '位置说明',
                          hintText: _restroomLocationHint(),
                          controller: _positionController,
                          maxLines: 4,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSectionCard(
                    context: context,
                    title: '洗手间标签',
                    subtitle: '这类标签适合做结构化筛选，后续可以直接映射到检索条件。',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _tagOptions.map((tag) {
                        final selected = _selectedTags.contains(tag);
                        return FilterChip(
                          label: Text(tag),
                          selected: selected,
                          showCheckmark: false,
                          onSelected: (_) {
                            setState(() {
                              if (selected) {
                                _selectedTags.remove(tag);
                              } else {
                                _selectedTags.add(tag);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSectionCard(
                    context: context,
                    title: '现场照片',
                    subtitle: '图片仍用于前端预览，当前版本暂未上传到后端。',
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildPhotoSlot(
                            context,
                            slotKey: 'entrance',
                            icon: Icons.add_a_photo_outlined,
                            label: '入口图',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildPhotoSlot(
                            context,
                            slotKey: 'sign',
                            icon: Icons.photo_camera_back_outlined,
                            label: '门牌图',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildPhotoSlot(
                            context,
                            slotKey: 'extra',
                            icon: Icons.note_add_outlined,
                            label: '补充图',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSectionCard(
                    context: context,
                    title: '补充说明',
                    subtitle: '补充当前这个洗手间点位的排队情况、开放时间、是否需过闸等信息。',
                    child: _buildTextAreaField(
                      context,
                      label: '备注',
                      hintText: '例如：工作日早高峰排队较多；22:30后可能关闭；需刷闸进入站内。',
                      controller: _notesController,
                      maxLines: 5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildSubmitButton(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Colors.transparent,
      body: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: useGlass
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: body,
              )
            : body,
      ),
    );
  }

  Widget _buildHeroCard(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.subway_rounded,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '地铁站卫生间发布',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onPrimaryContainer,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _selectedCity == null
                ? '正在连接地铁后端服务，拉取城市、线路和站点数据。'
                : '当前选择：${_selectedCity?.name ?? '-'} · ${_selectedLine?.name ?? '-'} · ${_selectedStation?.name ?? '-'}。每次提交只会为该站新增 1 个洗手间点位；如站内有多个，请分别提交。',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onPrimaryContainer.withValues(alpha: 0.9),
                  height: 1.5,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildDropdownField<T>(
    BuildContext context, {
    required String label,
    required IconData icon,
    required T? value,
    required String hintText,
    required bool isLoading,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?>? onChanged,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 2),
                if (isLoading)
                  Row(
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        hintText,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  )
                else
                  DropdownButtonHideUnderline(
                    child: DropdownButton<T>(
                      isExpanded: true,
                      value: value,
                      hint: Text(
                        hintText,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                      items: items,
                      onChanged: onChanged,
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                      dropdownColor: colorScheme.surface,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextAreaField(
    BuildContext context, {
    required String label,
    required String hintText,
    required TextEditingController controller,
    required int maxLines,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colorScheme.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: TextField(
        controller: controller,
        minLines: maxLines,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hintText,
          alignLabelWithHint: true,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(14),
        ),
      ),
    );
  }

  Widget _buildPhotoSlot(
    BuildContext context, {
    required String slotKey,
    required IconData icon,
    required String label,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final image = _selectedImages[slotKey];
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _pickImageForSlot(slotKey),
        child: Container(
          height: 92,
          decoration: BoxDecoration(
            color: colorScheme.surface.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.35),
            ),
          ),
          child: image == null
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(
                        File(image.path),
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        right: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.scrim.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            label,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: colorScheme.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _submitDraft,
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: _isSubmitting
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: colorScheme.onPrimary,
                ),
              )
            : const Text(
                '新增这个洗手间',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
      ),
    );
  }

  Widget _buildExistingRestroomsSection(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    if (_loadingStationRestrooms) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
        ),
      );
    }
    if (_stationRestroomsError != null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              _stationRestroomsError!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          TextButton.icon(
            onPressed: () {
              final cityCode = _selectedCityCode;
              final lineCode = _selectedLineCode;
              final stationCode = _selectedStationCode;
              if (cityCode != null && lineCode != null && stationCode != null) {
                _loadStationRestrooms(
                  cityCode: cityCode,
                  lineCode: lineCode,
                  stationCode: stationCode,
                );
              }
            },
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('重试'),
          ),
        ],
      );
    }
    if (_selectedStationCode == null) {
      return Text(
        '请先选择站点。',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
      );
    }
    if (_stationRestrooms.isEmpty) {
      return Text(
        '该站暂未收录洗手间，你提交的将是第 1 条记录。',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '已收录 ${_stationRestrooms.length} 处',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 10),
        ..._stationRestrooms.asMap().entries.map((entry) {
          final index = entry.key;
          final restroom = entry.value;
          final reviewCount =
              _stationRestroomReviewCounts[_buildRestroomReviewLocationId(
                    cityCode: _selectedCityCode ?? '',
                    lineCode: _selectedLineCode ?? '',
                    stationCode: _selectedStationCode ?? '',
                    restroom: restroom,
                    index: index,
                  )] ??
                  0;
          return Padding(
            padding: EdgeInsets.only(
                bottom: index == _stationRestrooms.length - 1 ? 0 : 10),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _openStationRestroomReviewPage(restroom, index),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${index + 1}',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              restroom.locationDesc,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    height: 1.35,
                                  ),
                            ),
                          ),
                          if ((restroom.zoneTag?.isNotEmpty ?? false))
                            const SizedBox(width: 8),
                          if ((restroom.zoneTag?.isNotEmpty ?? false))
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                restroom.zoneTag!,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: colorScheme.onSecondaryContainer,
                                    ),
                              ),
                            ),
                        ],
                      ),
                      if (restroom.featureTags.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: restroom.featureTags
                              .map(
                                (tag) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    tag,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 8),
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$reviewCount',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w700,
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
            ),
          );
        }),
      ],
    );
  }
}

class _PublishTypeOptionTile extends StatelessWidget {
  const _PublishTypeOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
