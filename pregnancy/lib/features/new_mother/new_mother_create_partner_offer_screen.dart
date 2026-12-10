import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/services/device_location.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_pick_offer_location_screen.dart';

/// New-mother side: partner creates a local offer.
class NewMotherCreatePartnerOfferScreen extends StatefulWidget {
  const NewMotherCreatePartnerOfferScreen({
    super.key,
    this.offerId,
    this.initialTitle,
    this.initialDetails,
    this.initialCategory,
    this.initialOfferType,
    this.initialLimitArea,
    this.initialImageAsset,
    this.initialLatitude,
    this.initialLongitude,
    this.initialPlaceLabel,
  });

  final String? offerId;
  final String? initialTitle;
  final String? initialDetails;
  final String? initialCategory;
  final String? initialOfferType;
  final bool? initialLimitArea;
  final String? initialImageAsset;
  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialPlaceLabel;

  bool get isEditing => offerId != null && offerId!.trim().isNotEmpty;

  @override
  State<NewMotherCreatePartnerOfferScreen> createState() =>
      _NewMotherCreatePartnerOfferScreenState();
}

class _NewMotherCreatePartnerOfferScreenState
    extends State<NewMotherCreatePartnerOfferScreen> {
  static const _samplePhotos = [
    'assets/images/nm_meal_lunch.png',
    'assets/images/nm_meal_dinner.png',
    'assets/images/new_mother_nutrition_hero_bowl.png',
  ];

  final _title = TextEditingController();
  final _details = TextEditingController();
  String _category = 'Meals';
  String _offerType = 'Free Support';
  bool _limitArea = true;
  final List<String> _photos = [_samplePhotos.first];
  bool _publishing = false;
  bool _locating = false;
  OfferLocationPick? _picked;

  @override
  void initState() {
    super.initState();
    final title = widget.initialTitle?.trim();
    if (title != null && title.isNotEmpty) _title.text = title;
    final details = widget.initialDetails?.trim();
    if (details != null && details.isNotEmpty) _details.text = details;
    final category = widget.initialCategory?.trim();
    if (category != null && category.isNotEmpty) _category = category;
    final offerType = widget.initialOfferType?.trim();
    if (offerType != null && offerType.isNotEmpty) _offerType = offerType;
    if (widget.initialLimitArea != null) _limitArea = widget.initialLimitArea!;
    final image = widget.initialImageAsset?.trim();
    if (image != null && image.isNotEmpty) {
      _photos
        ..clear()
        ..add(image);
    }
    final lat = widget.initialLatitude;
    final lng = widget.initialLongitude;
    if (lat != null && lng != null) {
      final label = widget.initialPlaceLabel?.trim();
      _picked = OfferLocationPick(
        latitude: lat,
        longitude: lng,
        label: label != null && label.isNotEmpty
            ? label
            : '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
        fromCurrentLocation: false,
      );
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  void _addPhoto() {
    if (_photos.length >= 4) return;
    setState(() {
      _photos.add(_samplePhotos[_photos.length % _samplePhotos.length]);
    });
  }

  Future<void> _pickCategory() async {
    const options = ['Meals', 'For Baby', 'For Me', 'Essentials', 'Discount'];
    final picked = await _pickOption('Category', options, _category);
    if (picked == null || !mounted) return;
    setState(() => _category = picked);
  }

  Future<void> _pickOfferType() async {
    const options = ['Free Support', 'Discount', 'Sponsorship', 'Donation'];
    final picked = await _pickOption('Offer Type', options, _offerType);
    if (picked == null || !mounted) return;
    setState(() => _offerType = picked);
  }

  Future<String?> _pickOption(
    String title,
    List<String> options,
    String current,
  ) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                for (final o in options)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      o,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: o == current
                            ? AppColors.magenta
                            : AppColors.textDark,
                      ),
                    ),
                    trailing: o == current
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.magenta,
                          )
                        : null,
                    onTap: () => Navigator.pop(context, o),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _chooseOnMap() async {
    final picked = await Navigator.of(context).push<OfferLocationPick>(
      MaterialPageRoute(
        builder: (_) => NewMotherPickOfferLocationScreen(
          initialLatitude: _picked?.latitude,
          initialLongitude: _picked?.longitude,
          initialLabel: _picked?.label,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _picked = picked);
  }

  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final place = await DeviceLocation.instance.capture();
      if (!mounted) return;
      setState(() {
        _picked = OfferLocationPick(
          latitude: place.latitude,
          longitude: place.longitude,
          label:
              '${place.latitude.toStringAsFixed(5)}, ${place.longitude.toStringAsFixed(5)}',
          fromCurrentLocation: true,
        );
      });
    } catch (e) {
      if (!mounted) return;
      if (DeviceLocation.instance.access != DeviceLocationAccess.granted) {
        await DeviceLocation.instance.openSettings();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _publish() async {
    if (_publishing) return;
    if (_title.text.trim().isEmpty || _details.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a title and a short description'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final place = _picked;
    if (place == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choose a location on the map, or use your current location'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _publishing = true);
    try {
      if (widget.isEditing) {
        await UserRepository.instance.updateLocalOffer(
          offerId: widget.offerId!,
          title: _title.text,
          details: _details.text,
          category: _category,
          offerType: _offerType,
          limitArea: _limitArea,
          imageAsset: _photos.first,
          latitude: place.latitude,
          longitude: place.longitude,
          placeLabel: place.label,
        );
      } else {
        await UserRepository.instance.publishLocalOffer(
          title: _title.text,
          details: _details.text,
          category: _category,
          offerType: _offerType,
          limitArea: _limitArea,
          imageAsset: _photos.first,
          latitude: place.latitude,
          longitude: place.longitude,
          placeLabel: place.label,
        );
      }
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Offer updated.'
                : 'Offer published at the location you selected.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final blocked = DeviceLocation.instance.access !=
          DeviceLocationAccess.granted;
      if (blocked) {
        await DeviceLocation.instance.openSettings();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  InputDecoration _fieldDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.magenta, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      widget.isEditing ? 'Edit Offer' : 'Create a New Offer',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  SizedBox(
                    height: 84,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final photo in _photos) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              photo,
                              width: 84,
                              height: 84,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 84,
                                height: 84,
                                color: AppColors.softPink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Material(
                          color: AppColors.softPink,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: _addPhoto,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 84,
                              height: 84,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.ringPink),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.photo_camera_outlined,
                                    color: AppColors.magenta,
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Add Photo',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.magenta,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Offer Title',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _fieldDecoration().copyWith(
                      hintText: 'New Mom Meal Support',
                    ),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Category',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _DropdownLike(
                    value: _category,
                    onTap: _pickCategory,
                    decoration: _fieldDecoration(),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Offer Type',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _DropdownLike(
                    value: _offerType,
                    onTap: _pickOfferType,
                    decoration: _fieldDecoration(),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Details',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _details,
                    maxLines: 4,
                    minLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _fieldDecoration().copyWith(
                      hintText:
                          'Free home-cooked meals for new mothers (up to 3 days).',
                    ),
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => setState(() => _limitArea = !_limitArea),
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: _limitArea
                                ? AppColors.magenta
                                : AppColors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: _limitArea
                                  ? AppColors.magenta
                                  : Colors.grey.shade400,
                            ),
                          ),
                          child: _limitArea
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _limitArea
                                ? 'Only mothers within 5 km of me can see this'
                                : 'Mothers up to 20 km away can see this',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SelectedLocationCard(
                    pick: _picked,
                    locating: _locating,
                    onChooseMap: _chooseOnMap,
                    onUseCurrent: _useCurrentLocation,
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _publishing ? null : _publish,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor:
                        AppColors.magenta.withValues(alpha: 0.55),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: _publishing
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppColors.white,
                          ),
                        )
                      : Text(
                          widget.isEditing ? 'Save changes' : 'Publish Offer',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DropdownLike extends StatelessWidget {
  const _DropdownLike({
    required this.value,
    required this.onTap,
    required this.decoration,
  });

  final String value;
  final VoidCallback onTap;
  final InputDecoration decoration;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: decoration.copyWith(
          suffixIcon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.textMuted,
          ),
        ),
        child: Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
      ),
    );
  }
}

class _SelectedLocationCard extends StatelessWidget {
  const _SelectedLocationCard({
    required this.pick,
    required this.locating,
    required this.onChooseMap,
    required this.onUseCurrent,
  });

  final OfferLocationPick? pick;
  final bool locating;
  final VoidCallback onChooseMap;
  final VoidCallback onUseCurrent;

  @override
  Widget build(BuildContext context) {
    final selected = pick;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (selected != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 140,
                child: GoogleMap(
                  key: ValueKey(
                    '${selected.latitude},${selected.longitude}',
                  ),
                  initialCameraPosition: CameraPosition(
                    target: LatLng(selected.latitude, selected.longitude),
                    zoom: 15,
                  ),
                  markers: {
                    Marker(
                      markerId: const MarkerId('offer'),
                      position: LatLng(
                        selected.latitude,
                        selected.longitude,
                      ),
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueMagenta,
                      ),
                    ),
                  },
                  liteModeEnabled: true,
                  zoomControlsEnabled: false,
                  myLocationButtonEnabled: false,
                  mapToolbarEnabled: false,
                  scrollGesturesEnabled: false,
                  zoomGesturesEnabled: false,
                  rotateGesturesEnabled: false,
                  tiltGesturesEnabled: false,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              selected.fromCurrentLocation
                  ? 'Current location'
                  : 'Selected location',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              selected.label,
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.3,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 10),
          ] else
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'Choose where mothers can find this offer.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: locating ? null : onChooseMap,
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: Text(
                    selected == null ? 'Choose on map' : 'Change',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.magenta,
                    side: const BorderSide(color: AppColors.magenta),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: locating ? null : onUseCurrent,
                  icon: locating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Icon(Icons.my_location_rounded, size: 18),
                  label: const Text(
                    'Current',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
