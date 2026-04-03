import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/recycling_log.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/app_state.dart';
import '../../services/firestore_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final t = AppLocalizations.of(context);
    if (user == null) {
      return const Center(child: Text('Not authenticated'));
    }

    final firestore = FirestoreService();
    final authService = AuthService();

    return StreamBuilder<UserProfile>(
      stream: firestore.userProfileStream(user.uid),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final profile = snapshot.data!;
        final progress = (profile.points % 100) / 100;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(t.t('profile'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.person, color: Color(0xFF2E7D32)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(profile.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(profile.email, style: TextStyle(color: Colors.grey.shade600)),
                        ],
                      ),
                    ),
                    Chip(
                      backgroundColor: profile.isPremium ? const Color(0xFF2E7D32) : const Color(0xFFE8F5E9),
                      label: Text(profile.isPremium ? t.t('premium') : t.t('free'),
                          style: TextStyle(color: profile.isPremium ? Colors.white : const Color(0xFF1B5E20))),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: const Color(0xFF2E7D32),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${t.t('points')}: ${profile.points}',
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                    Text('${t.t('level')}: ${profile.level}', style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(value: progress, backgroundColor: Colors.white24, color: Colors.white),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () async {
                    final controller = TextEditingController(text: profile.name);
                    final result = await showDialog<String>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(t.t('editProfile')),
                        content: TextField(controller: controller),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: Text(t.t('save'))),
                        ],
                      ),
                    );
                    if (result != null && result.isNotEmpty) {
                      await firestore.updateUserName(user.uid, result);
                    }
                  },
                  child: Text(t.t('editProfile')),
                ),
                OutlinedButton(
                  onPressed: () async {
                    final appState = context.read<AppState>();
                    final lang = await showDialog<String>(
                      context: context,
                      builder: (context) => SimpleDialog(
                        title: Text(t.t('changeLanguage')),
                        children: [
                          SimpleDialogOption(
                            onPressed: () => Navigator.pop(context, 'en'),
                            child: const Text('English'),
                          ),
                          SimpleDialogOption(
                            onPressed: () => Navigator.pop(context, 'ru'),
                            child: const Text('Русский'),
                          ),
                          SimpleDialogOption(
                            onPressed: () => Navigator.pop(context, 'kk'),
                            child: const Text('Қазақша'),
                          ),
                        ],
                      ),
                    );
                    if (lang != null) {
                      await appState.setLanguage(lang);
                      await firestore.updateUserLanguage(user.uid, lang);
                    }
                  },
                  child: Text(t.t('changeLanguage')),
                ),
                OutlinedButton(
                  onPressed: () => firestore.updatePremium(user.uid, !profile.isPremium),
                  child: Text(profile.isPremium ? t.t('free') : t.t('upgrade')),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(t.t('history'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            StreamBuilder<List<RecyclingLog>>(
              stream: firestore.userLogsStream(user.uid),
              builder: (context, logsSnapshot) {
                if (!logsSnapshot.hasData) {
                  return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
                }
                final logs = logsSnapshot.data!;
                if (logs.isEmpty) {
                  return Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(t.t('noLogs'))));
                }
                return Column(
                  children: logs.map((log) {
                    return Card(
                      child: ListTile(
                        leading: log.imageUrl.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(log.imageUrl, width: 48, height: 48, fit: BoxFit.cover),
                              )
                            : const Icon(Icons.recycling),
                        title: Text(log.wasteType.toUpperCase()),
                        subtitle: Text('${t.t('confidence')}: ${(log.confidence * 100).toStringAsFixed(1)}%'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => firestore.deleteLog(log.id),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => authService.signOut(),
                child: Text(t.t('signOut')),
              ),
            ),
          ],
        );
      },
    );
  }
}
