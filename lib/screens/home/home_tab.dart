import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/recycling_log.dart';
import '../../models/user_profile.dart';
import '../../services/firestore_service.dart';

class HomeTab extends StatelessWidget {
  final VoidCallback onStartScan;

  const HomeTab({super.key, required this.onStartScan});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final t = AppLocalizations.of(context);
    if (user == null) {
      return const Center(child: Text('Not authenticated'));
    }

    final firestore = FirestoreService();

    return StreamBuilder<UserProfile>(
      stream: firestore.userProfileStream(user.uid),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final profile = snapshot.data!;
        final progress = (profile.points % 100) / 100;
        return StreamBuilder<List<RecyclingLog>>(
          stream: firestore.userLogsStream(user.uid),
          builder: (context, logsSnapshot) {
            final logs = logsSnapshot.data ?? [];
            final recent = logs.take(3).toList();
            final totalScans = logs.length;
            final pointsEarned = logs.fold<int>(0, (sum, l) => sum + 10);

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.t('dailyTip'), style: TextStyle(color: Colors.grey.shade600)),
                          const SizedBox(height: 6),
                          Text(profile.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    Chip(
                      backgroundColor: const Color(0xFF2E7D32),
                      label: Text('${profile.points} pts', style: const TextStyle(color: Colors.white)),
                    ),
                  ],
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
                        Text(t.t('levelProgress'),
                            style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Text('${profile.points}',
                            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white)),
                        Text(t.t('points'), style: const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(value: progress, backgroundColor: Colors.white24, color: Colors.white),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _StatCard(label: t.t('scan'), value: '$totalScans', icon: Icons.camera_alt),
                    const SizedBox(width: 12),
                    _StatCard(label: t.t('points'), value: '$pointsEarned', icon: Icons.emoji_events_outlined),
                    const SizedBox(width: 12),
                    _StatCard(label: t.t('level'), value: '${profile.level}', icon: Icons.trending_up),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onStartScan,
                    icon: const Icon(Icons.camera_alt),
                    label: Text(t.t('startScanning')),
                  ),
                ),
                const SizedBox(height: 20),
                Text(t.t('recentLogs'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                if (recent.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Icon(Icons.camera_alt_outlined, size: 32, color: Color(0xFF2E7D32)),
                          const SizedBox(height: 8),
                          Text(t.t('noLogs')),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: onStartScan,
                            child: Text(t.t('startScanning')),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...recent.map(
                    (log) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.recycling),
                        title: Text(log.wasteType.toUpperCase()),
                        subtitle: Text('${t.t('confidence')}: ${(log.confidence * 100).toStringAsFixed(1)}%'),
                        trailing: Text('${log.timestamp.day}.${log.timestamp.month}'),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Text(t.t('materials'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    _GuideChip(label: 'Plastic', icon: Icons.local_drink_outlined),
                    _GuideChip(label: 'Paper', icon: Icons.description_outlined),
                    _GuideChip(label: 'Glass', icon: Icons.wine_bar_outlined),
                    _GuideChip(label: 'Metal', icon: Icons.inventory_2_outlined),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatCard({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          child: Column(
            children: [
              Icon(icon, color: const Color(0xFF2E7D32)),
              const SizedBox(height: 6),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideChip extends StatelessWidget {
  final String label;
  final IconData icon;

  const _GuideChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18, color: const Color(0xFF2E7D32)),
      label: Text(label),
      side: const BorderSide(color: Color(0xFFC8E6C9)),
      backgroundColor: Colors.white,
    );
  }
}
