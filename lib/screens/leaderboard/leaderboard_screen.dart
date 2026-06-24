import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/leaderboard_entry.dart';
import '../../providers/auth_provider.dart';
import '../../providers/service_provider.dart';
import '../../widgets/gradient_background.dart';

final leaderboardProvider = FutureProvider.family<List<LeaderboardEntry>, String>((ref, type) async {
  final db = ref.read(databaseServiceProvider);
  // Ensure we also inject the current user into the leaderboard for mock testing
  final currentUser = ref.watch(authProvider).value;
  if (currentUser != null) {
    await db.updateLeaderboardScore(
      currentUser.uid,
      currentUser.displayName,
      currentUser.totalQuizzesCompleted * 100, // 100 points per completed quiz
      currentUser.badges,
    );
  }
  return db.getLeaderboard(type);
});

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GradientBackground(
      appBar: AppBar(
        title: const Text(
          'Rankings',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'Weekly Challenge'),
            Tab(text: 'Global Hall of Fame'),
          ],
        ),
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(32),
            topRight: Radius.circular(32),
          ),
        ),
        margin: const EdgeInsets.only(top: 12),
        child: TabBarView(
          controller: _tabController,
          children: [
            _LeaderboardTab(type: 'weekly'),
            _LeaderboardTab(type: 'global'),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardTab extends ConsumerWidget {
  final String type;

  const _LeaderboardTab({required this.type});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final leaderboardAsync = ref.watch(leaderboardProvider(type));
    final currentUser = ref.watch(authProvider).value;

    return leaderboardAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
      data: (entries) {
        if (entries.isEmpty) {
          return const Center(child: Text('No rank entries found.'));
        }

        // Split top 3 and the rest
        final topThree = entries.take(3).toList();
        final theRest = entries.skip(3).toList();

        // Standard podium positioning: [Silver (Rank 2), Gold (Rank 1), Bronze (Rank 3)]
        LeaderboardEntry? gold = topThree.isNotEmpty ? topThree[0] : null;
        LeaderboardEntry? silver = topThree.length > 1 ? topThree[1] : null;
        LeaderboardEntry? bronze = topThree.length > 2 ? topThree[2] : null;

        return RefreshIndicator(
          onRefresh: () => ref.refresh(leaderboardProvider(type).future),
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              // Visual Podium Row
              if (gold != null) ...[
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Silver (Place 2)
                    if (silver != null)
                      _buildPodiumBlock(
                        context: context,
                        entry: silver,
                        rank: 2,
                        height: 110,
                        color: Colors.grey.shade300,
                        accentColor: Colors.blueGrey,
                      )
                    else
                      const SizedBox(width: 80),
                    
                    const SizedBox(width: 12),
                    
                    // Gold (Place 1)
                    _buildPodiumBlock(
                      context: context,
                      entry: gold,
                      rank: 1,
                      height: 140,
                      color: const Color(0xFFFFD700), // Gold
                      accentColor: Colors.amber.shade800,
                    ),
                    
                    const SizedBox(width: 12),
                    
                    // Bronze (Place 3)
                    if (bronze != null)
                      _buildPodiumBlock(
                        context: context,
                        entry: bronze,
                        rank: 3,
                        height: 95,
                        color: const Color(0xFFCD7F32), // Bronze
                        accentColor: Colors.brown,
                      )
                    else
                      const SizedBox(width: 80),
                  ],
                ),
                const SizedBox(height: 32),
              ],

              // Remaining Rank list
              Text(
                'Top Performers',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: theRest.length,
                itemBuilder: (context, index) {
                  final entry = theRest[index];
                  final isCurrentUser = currentUser?.displayName == entry.username;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: isCurrentUser 
                        ? theme.primaryColor.withOpacity(0.15) 
                        : theme.cardTheme.color,
                    elevation: 1,
                    child: ListTile(
                      leading: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 28,
                            alignment: Alignment.center,
                            child: Text(
                              '${entry.rank}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isCurrentUser ? theme.primaryColor : Colors.grey,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          CircleAvatar(
                            backgroundColor: theme.primaryColor.withOpacity(0.1),
                            child: Text(
                              entry.username.substring(0, min(2, entry.username.length)).toUpperCase(),
                              style: TextStyle(color: theme.primaryColor, fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.username,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (entry.badges.contains('Genius'))
                            const Tooltip(message: 'Genius', child: Icon(Icons.psychology, color: Colors.purple, size: 18))
                          else if (entry.badges.contains('Quiz Master'))
                            const Tooltip(message: 'Quiz Master', child: Icon(Icons.school, color: Colors.orange, size: 18))
                          else if (entry.badges.contains('Fast Learner'))
                            const Tooltip(message: 'Fast Learner', child: Icon(Icons.bolt, color: Colors.amber, size: 18)),
                        ],
                      ),
                      trailing: Text(
                        '${entry.score} pts',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPodiumBlock({
    required BuildContext context,
    required LeaderboardEntry entry,
    required int rank,
    required double height,
    required Color color,
    required Color accentColor,
  }) {
    final theme = Theme.of(context);

    return Column(
      children: [
        // User Name Label
        Text(
          entry.username.split('_').first,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          '${entry.score} pts',
          style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurface.withOpacity(0.6), fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        
        // Podium Column
        Container(
          width: 80,
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color, color.withOpacity(0.7)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (rank == 1)
                const Icon(Icons.workspace_premium, color: Colors.white, size: 28)
              else
                CircleAvatar(
                  radius: 14,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  child: Text(
                    '$rank',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                '#$rank',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  int min(int a, int b) => a < b ? a : b;
}
