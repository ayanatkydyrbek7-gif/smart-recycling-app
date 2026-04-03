import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/app_localizations.dart';
import '../../models/recycling_log.dart';
import '../../models/user_profile.dart';
import '../../services/ai_service.dart';
import '../../services/firestore_service.dart';
import '../../services/storage_service.dart';
import '../../widgets/primary_button.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _picker = ImagePicker();
  final _aiService = AiService();
  final _firestore = FirestoreService();
  final _storage = StorageService();

  File? _imageFile;
  ClassificationResult? _result;
  bool _loading = false;
  bool _confirmed = false;

  Future<void> _pick(ImageSource source, UserProfile profile) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() {
      _loading = true;
      _result = null;
    });

    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 80);
      if (picked == null) {
        setState(() => _loading = false);
        return;
      }
      final file = File(picked.path);
      setState(() => _imageFile = file);

      final result = await _aiService.classify(isPremium: profile.isPremium);
      setState(() {
        _result = result;
        _confirmed = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Scan failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  int _pointsFor(double confidence) {
    if (confidence > 0.9) return 20;
    if (confidence > 0.8) return 15;
    return 10;
  }

  Future<void> _confirm(UserProfile profile) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _imageFile == null || _result == null) return;
    setState(() => _loading = true);
    try {
      final imageUrl = await _storage.uploadRecyclingImage(_imageFile!, user.uid);
      final log = RecyclingLog(
        id: '',
        userId: user.uid,
        imageUrl: imageUrl,
        wasteType: _result!.wasteType,
        confidence: _result!.confidence,
        timestamp: DateTime.now(),
      );
      await _firestore.createLog(log);
      await _firestore.updateUserPoints(user.uid, _pointsFor(_result!.confidence));
      setState(() => _confirmed = true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Points added!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final t = AppLocalizations.of(context);
    if (user == null) {
      return const Center(child: Text('Not authenticated'));
    }

    return StreamBuilder<UserProfile>(
      stream: _firestore.userProfileStream(user.uid),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final profile = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(t.t('scan'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(t.t('scanTip'), style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 16),
            Container(
              height: 260,
              decoration: BoxDecoration(
                color: _loading ? const Color(0xFFE8F5E9) : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFF2E7D32), width: 2),
              ),
              child: Stack(
                children: [
                  if (_imageFile != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.file(_imageFile!, height: 260, width: double.infinity, fit: BoxFit.cover),
                    )
                  else
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 110,
                            height: 110,
                            decoration: BoxDecoration(
                              color: const Color(0xFF2E7D32).withAlpha(20),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.line_weight, size: 52, color: Color(0xFF2E7D32)),
                          ),
                          const SizedBox(height: 12),
                          Text('Point camera at waste', style: TextStyle(color: Colors.grey.shade600)),
                        ],
                      ),
                    ),
                  ..._corners(),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : () => _pick(ImageSource.camera, profile),
                    icon: const Icon(Icons.camera_alt),
                    label: Text(t.t('takePhoto')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loading ? null : () => _pick(ImageSource.gallery, profile),
                    icon: const Icon(Icons.image_outlined),
                    label: Text(t.t('uploadPhoto')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFC8E6C9)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Color(0xFF2E7D32)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Use clear lighting for better results.',
                      style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_result != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${t.t('result')}: ${_result!.wasteType.toUpperCase()}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text('${t.t('confidence')}: ${(_result!.confidence * 100).toStringAsFixed(1)}%'),
                      const SizedBox(height: 8),
                      Text(_result!.recommendation),
                      const SizedBox(height: 12),
                      PrimaryButton(
                        label: _confirmed ? 'Saved' : t.t('confirmRecycling'),
                        onPressed: _loading || _confirmed ? null : () => _confirm(profile),
                        loading: _loading,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _corners() {
    const size = 26.0;
    const border = BorderSide(color: Color(0xFF2E7D32), width: 3);
    return [
      Positioned(
        top: -2,
        left: -2,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(border: Border(top: border, left: border)),
        ),
      ),
      Positioned(
        top: -2,
        right: -2,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(border: Border(top: border, right: border)),
        ),
      ),
      Positioned(
        bottom: -2,
        left: -2,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(border: Border(bottom: border, left: border)),
        ),
      ),
      Positioned(
        bottom: -2,
        right: -2,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(border: Border(bottom: border, right: border)),
        ),
      ),
    ];
  }
}
