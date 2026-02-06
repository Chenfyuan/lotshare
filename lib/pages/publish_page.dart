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
import '../widgets/m3_rating_bar.dart';
import '../widgets/app_toast.dart';
import '../l10n/app_localizations.dart';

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
              if (_selectedImages.length < _maxImages)
                _buildAddPhotoCard(),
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
                            mapType:
                                isDark ? MapType.night : MapType.normal,
                            initialCameraPosition: const CameraPosition(
                              target: LatLng(
                                  _defaultLatitude, _defaultLongitude),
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
    final streetText = (street?.isNotEmpty ?? false)
        ? '$street${streetNum ?? ''}'
        : null;
    final areaText = [province, city, district]
        .where((item) => item != null && item!.isNotEmpty)
        .map((item) => item!)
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
    final allSelected =
        _selectedFacilities.length == _facilityOptions.length;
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
              builder: (context) =>
                  _buildSelectAllButton(context, allSelected),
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
    final backgroundColor = allSelected
        ? colorScheme.primaryContainer
        : colorScheme.surface;
    final borderColor = allSelected
        ? colorScheme.primary.withOpacity(0.6)
        : colorScheme.outline;
    final textColor = allSelected
        ? colorScheme.onPrimaryContainer
        : colorScheme.primary;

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
                    color:
                        isSelected ? colorScheme.secondary : colorScheme.outline,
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
