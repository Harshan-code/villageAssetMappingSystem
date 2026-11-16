import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/nlp/issue_parser.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/location_service.dart';
import '../../models/enums.dart';
import '../../models/grievance_model.dart';
import '../../providers/app_state_provider.dart';
import '../common/badges.dart';
import '../common/dialogs.dart';
import '../common/language_menu.dart';

Future<Grievance?> showReportIssueDialog(
  BuildContext context, {
  LatLng? initialLocation,
  String? initialAssetId,
}) {
  return showDialog<Grievance?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ReportIssueDialog(
      initialLocation: initialLocation,
      initialAssetId: initialAssetId,
    ),
  );
}

class ReportIssueDialog extends StatefulWidget {
  const ReportIssueDialog({super.key, this.initialLocation, this.initialAssetId});

  final LatLng? initialLocation;
  final String? initialAssetId;

  @override
  State<ReportIssueDialog> createState() => _ReportIssueDialogState();
}

class _ReportIssueDialogState extends State<ReportIssueDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _descriptionController = TextEditingController();
  final SpeechToText _speech = SpeechToText();

  bool _speechReady = false;
  bool _listening = false;
  String _speechStatus = '';
  ParsedIssue? _parsed;
  AssetCategory _category = AssetCategory.water;
  int _urgency = 5;
  LatLng? _location;
  bool _locating = false;
  String? _locationMessage;
  Uint8List? _photoBytes;
  String? _photoName;
  bool _submitting = false;
  String? _linkedAssetName;
  Grievance? _submitted;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    if (state.userName != 'Guest Citizen') _nameController.text = state.userName;
    if (state.userContact.isNotEmpty) _contactController.text = state.userContact;
    _location = widget.initialLocation;
    _initSpeech();
    if (_location != null) _refreshLinkedAsset();
  }

  Future<void> _initSpeech() async {
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() {
            _speechStatus = status;
            _listening = _speech.isListening;
          });
        },
        onError: (_) {
          if (!mounted) return;
          setState(() => _listening = false);
        },
      );
      if (mounted) setState(() => _speechReady = available);
    } catch (_) {
      if (mounted) setState(() => _speechReady = false);
    }
  }

  @override
  void dispose() {
    _speech.stop();
    _nameController.dispose();
    _contactController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _analyze() {
    final raw = _descriptionController.text.trim();
    if (raw.isEmpty) {
      showToast(context, 'Enter or speak the issue description first.', isError: true);
      return;
    }
    final parsed = IssueParser.parse(raw);
    setState(() {
      _parsed = parsed;
      if (parsed.category != null) _category = parsed.category!;
      _urgency = parsed.urgencyScore;
      _descriptionController.text = parsed.description;
    });
    _refreshLinkedAsset();
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    if (!_speechReady) {
      showToast(
        context,
        'Voice input is unavailable in this browser. You can type the issue instead.',
        isError: true,
      );
      return;
    }
    final locale = context.read<LocaleProvider>();
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _descriptionController.text = result.recognizedWords;
          _descriptionController.selection = TextSelection.fromPosition(
            TextPosition(offset: _descriptionController.text.length),
          );
        });
      },
      listenOptions: SpeechListenOptions(
        localeId: locale.language.speechLocale,
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: true,
      ),
    );
  }

  Future<void> _detectLocation() async {
    setState(() {
      _locating = true;
      _locationMessage = null;
    });
    final result = await LocationService.currentPosition();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _location = result.position;
      _locationMessage = result.isFallback
          ? (result.message ?? 'Using village centre.')
          : 'GPS location captured.';
    });
    _refreshLinkedAsset();
  }

  void _refreshLinkedAsset() {
    final state = context.read<AppState>();
    final asset = state.nearestAssetForCategory(_category, _location);
    setState(() => _linkedAssetName = asset?.name);
  }

  Future<void> _pickPhoto() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.image);
      if (files.isEmpty) return;
      final file = files.single;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return;
      setState(() {
        _photoBytes = bytes;
        _photoName = file.name;
      });
    } catch (e) {
      if (mounted) showToast(context, 'Could not attach photo: $e', isError: true);
    }
  }

  Future<void> _submit() async {
    if (_submitting || _submitted != null) return;
    final desc = _descriptionController.text.trim();
    if (desc.isEmpty) {
      showToast(context, 'Please describe the issue.', isError: true);
      return;
    }
    setState(() => _submitting = true);
    final grievance = await context.read<AppState>().submitGrievance(
          citizenName: _nameController.text,
          contactNumber: _contactController.text,
          description: _parsed?.description ?? desc,
          category: _category,
          urgencyScore: _urgency,
          assetId: widget.initialAssetId,
          location: _location,
          photoBytes: _photoBytes,
          photoName: _photoName,
        );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _submitted = grievance;
    });
    if (grievance == null) {
      showToast(
        context,
        context.read<AppState>().error ?? 'Could not submit the complaint.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();

    if (_submitted != null) {
      return AppDialogShell(
        title: locale.t('successTitle'),
        subtitle: locale.t('privacy'),
        icon: Icons.verified_rounded,
        iconColor: AppColors.emerald,
        maxWidth: 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.emeraldSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.emerald.withValues(alpha: 0.18)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${locale.t('ticketId')}: ${_submitted!.ticketCode}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.emeraldDeep,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    locale.t('successBody'),
                    style: const TextStyle(fontSize: 11.5, height: 1.5, color: AppColors.inkSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                GrievanceStatusBadge(_submitted!.status),
                UrgencyBadge(_submitted!.urgencyScore),
                if (_linkedAssetName != null)
                  Pill(
                    label: _linkedAssetName!,
                    icon: Icons.place_rounded,
                    color: AppColors.indigo,
                    tint: AppColors.indigoSoft,
                    dense: true,
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(_submitted),
                  child: Text(locale.t('done')),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return AppDialogShell(
      title: locale.t('reportIssueKn'),
      subtitle: locale.t('heroSubtitle'),
      icon: Icons.campaign_rounded,
      iconColor: AppColors.indigo,
      maxWidth: 760,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            locale.t('aiParsed'),
            style: const TextStyle(fontSize: 9.5, color: AppColors.inkMuted),
          ),
          Row(
            children: [
              OutlinedButton(
                onPressed: _submitting ? null : () => Navigator.of(context).pop(),
                child: Text(locale.t('cancel')),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.send_rounded, size: 16),
                label: Text(_submitting ? locale.t('analyzing') : locale.t('submitReport')),
              ),
            ],
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    locale.t('selectLanguage'),
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkSecondary),
                  ),
                ),
                const LanguageMenu(compact: true),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              locale.t('speakOrType'),
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkSecondary),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _descriptionController,
                    minLines: 4,
                    maxLines: 6,
                    decoration: InputDecoration(
                      hintText: locale.t('voiceHint'),
                      alignLabelWithHint: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  children: [
                    Tooltip(
                      message: _listening ? locale.t('listening') : locale.t('tapToSpeak'),
                      child: Material(
                        color: _listening ? AppColors.rose : AppColors.indigo,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _toggleListening,
                          child: SizedBox(
                            width: 52,
                            height: 52,
                            child: Icon(
                              _listening ? Icons.stop_rounded : Icons.mic_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _analyze,
                      style: OutlinedButton.styleFrom(minimumSize: const Size(52, 34), padding: const EdgeInsets.symmetric(horizontal: 10)),
                      child: Text(locale.t('analyze'), style: const TextStyle(fontSize: 10.5)),
                    ),
                  ],
                ),
              ],
            ),
            if (_speechStatus.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _listening ? locale.t('listening') : _speechStatus,
                  style: const TextStyle(fontSize: 10, color: AppColors.inkMuted),
                ),
              ),
            if (_parsed != null) ...[
              const SizedBox(height: 14),
              _NlpResultCard(
                parsed: _parsed!,
                category: _category,
                urgency: _urgency,
                linkedAssetName: _linkedAssetName,
                onCategoryChanged: (value) {
                  setState(() => _category = value);
                  _refreshLinkedAsset();
                },
                onUrgencyChanged: (value) => setState(() => _urgency = value.round()),
              ),
            ] else ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<AssetCategory>(
                      value: _category,
                      decoration: InputDecoration(labelText: locale.t('assetCategory')),
                      items: AssetCategory.values
                          .map((c) => DropdownMenuItem(value: c, child: Text(c.label, style: const TextStyle(fontSize: 12.5))))
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _category = value);
                        _refreshLinkedAsset();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InputDecorator(
                      decoration: InputDecoration(labelText: '${locale.t('urgencyLevel')} ($_urgency/10)'),
                      child: Slider(
                        value: _urgency.toDouble(),
                        min: 1,
                        max: 10,
                        divisions: 9,
                        onChanged: (v) => setState(() => _urgency = v.round()),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _ActionTile(
                  icon: _photoBytes == null ? Icons.add_a_photo_outlined : Icons.photo_camera_rounded,
                  label: _photoBytes == null ? locale.t('addPhoto') : locale.t('photoAttached'),
                  color: _photoBytes == null ? AppColors.indigo : AppColors.emerald,
                  onTap: _pickPhoto,
                ),
                _ActionTile(
                  icon: Icons.my_location_rounded,
                  label: _locating
                      ? '...'
                      : (_location == null ? locale.t('detectLocation') : locale.t('gpsPinned')),
                  color: _location == null ? AppColors.teal : AppColors.emerald,
                  onTap: _locating ? null : _detectLocation,
                ),
                if (_location != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _locationMessage ?? '${_location!.latitude.toStringAsFixed(5)}, ${_location!.longitude.toStringAsFixed(5)}',
                      style: const TextStyle(fontSize: 10, color: AppColors.inkMuted),
                    ),
                  ),
              ],
            ),
            if (_photoBytes != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(_photoBytes!, height: 140, width: 220, fit: BoxFit.cover),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              locale.t('citizenDetails'),
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkSecondary),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameController,
                    decoration: InputDecoration(labelText: locale.t('fullName')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _contactController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(labelText: locale.t('contactNumber')),
                  ),
                ),
              ],
            ),
            if (_linkedAssetName != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  '${locale.t('matchAsset')}: $_linkedAssetName',
                  style: const TextStyle(fontSize: 10.5, color: AppColors.indigo, fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NlpResultCard extends StatelessWidget {
  const _NlpResultCard({
    required this.parsed,
    required this.category,
    required this.urgency,
    required this.linkedAssetName,
    required this.onCategoryChanged,
    required this.onUrgencyChanged,
  });

  final ParsedIssue parsed;
  final AssetCategory category;
  final int urgency;
  final String? linkedAssetName;
  final ValueChanged<AssetCategory> onCategoryChanged;
  final ValueChanged<double> onUrgencyChanged;

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.indigoMist,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.indigo.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, size: 16, color: AppColors.indigo),
              const SizedBox(width: 6),
              Text(
                locale.t('nlpResult'),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.ink),
              ),
              const Spacer(),
              Pill(
                label: '${(parsed.confidence * 100).round()}%',
                color: AppColors.indigo,
                tint: Colors.white.withValues(alpha: 0.7),
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<AssetCategory>(
                  value: category,
                  decoration: InputDecoration(labelText: locale.t('assetCategory'), isDense: true),
                  items: AssetCategory.values
                      .map((c) => DropdownMenuItem(value: c, child: Text(c.label, style: const TextStyle(fontSize: 12))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) onCategoryChanged(v);
                  },
                ),
              ),
              SizedBox(
                width: 220,
                child: InputDecorator(
                  decoration: InputDecoration(labelText: '${locale.t('urgencyLevel')} ($urgency/10)', isDense: true),
                  child: Slider(
                    value: urgency.toDouble(),
                    min: 1,
                    max: 10,
                    divisions: 9,
                    onChanged: onUrgencyChanged,
                  ),
                ),
              ),
              if (linkedAssetName != null)
                Pill(label: linkedAssetName!, icon: Icons.place_rounded, color: AppColors.teal, tint: AppColors.tealSoft, dense: true),
            ],
          ),
          if (parsed.keywords.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${locale.t('keywords')}: ${parsed.keywords.join(', ')}',
              style: const TextStyle(fontSize: 10, color: AppColors.inkMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.label, required this.color, this.onTap});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
