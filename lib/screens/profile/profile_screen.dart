import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../providers/auth_provider.dart';
import '../../providers/flashcards_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/stats_provider.dart';
import '../../widgets/gradient_background.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late TextEditingController _nameController;
  bool _isEditingName = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _nameController = TextEditingController();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _showExportDialog(String jsonStr) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Export Flashcards'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Your flashcards are formatted in JSON below. Copy them to your clipboard to save or transfer them.'),
              const SizedBox(height: 16),
              Container(
                height: 150,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    jsonStr,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Close'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: jsonStr));
                context.pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Flashcard JSON copied to clipboard!')),
                );
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy JSON'),
            ),
          ],
        );
      },
    );
  }

  void _showImportDialog() {
    final importController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Import Flashcards'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Paste the Flashcards JSON text here to import them:'),
              const SizedBox(height: 12),
              TextField(
                controller: importController,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText: '[\n  {\n    "name": "My Set",\n    ...\n  }\n]',
                  border: OutlineInputBorder(),
                ),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final text = importController.text.trim();
                if (text.isNotEmpty) {
                  try {
                    await ref.read(flashcardSetsProvider.notifier).importFromJSON(text);
                    context.pop();
                    ref.invalidate(statsProvider); // Refresh statistics charts
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Flashcard sets imported successfully!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to import: ${e.toString()}'),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                  }
                }
              },
              child: const Text('Import'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userProfile = ref.watch(authProvider).value;
    final isDarkMode = ref.watch(settingsProvider).themeMode == ThemeMode.dark;

    if (userProfile == null) {
      return const Scaffold(body: Center(child: Text('Loading Profile...')));
    }

    if (!_isEditingName && _nameController.text != userProfile.displayName) {
      _nameController.text = userProfile.displayName;
    }

    return GradientBackground(
      appBar: AppBar(
        title: const Text(
          'Profile Dashboard',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'Progress & Stats'),
            Tab(text: 'Preferences'),
          ],
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          // Profile header banner
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  backgroundImage: userProfile.photoUrl != null
                      ? NetworkImage(userProfile.photoUrl!)
                      : null,
                  child: userProfile.photoUrl == null
                      ? Text(
                          userProfile.displayName.isNotEmpty
                              ? userProfile.displayName.substring(0, 1).toUpperCase()
                              : '?',
                          style: const TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold),
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _isEditingName
                          ? Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _nameController,
                                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(vertical: 8),
                                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white54)),
                                      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
                                    ),
                                    autofocus: true,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.check, color: Colors.white),
                                  onPressed: () async {
                                    final name = _nameController.text.trim();
                                    if (name.isNotEmpty) {
                                      await ref.read(authProvider.notifier).updateProfileName(name);
                                    }
                                    setState(() => _isEditingName = false);
                                  },
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    userProfile.displayName,
                                    style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.white, size: 20),
                                  onPressed: () => setState(() => _isEditingName = true),
                                ),
                              ],
                            ),
                      Text(
                        userProfile.email,
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Tab content container
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildStatsTab(context, ref),
                  _buildSettingsTab(context, ref, isDarkMode),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsTab(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final statsAsync = ref.watch(statsProvider);

    return statsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error loading stats: $err')),
      data: (stats) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Statistics numerical overview row
              Row(
                children: [
                  Expanded(
                    child: _buildMetricMiniCard(
                      theme: theme,
                      icon: Icons.check_circle_outline,
                      color: Colors.green,
                      title: 'Avg. Score',
                      value: '${stats.averageQuizScore.toStringAsFixed(0)}%',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricMiniCard(
                      theme: theme,
                      icon: Icons.timer_outlined,
                      color: Colors.blue,
                      title: 'Study Time',
                      value: '${stats.dailyStudyTime.toStringAsFixed(1)}m',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Weekly Progress Bar Chart
              Text(
                'Weekly Quiz Challenges Done',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 180,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: 5,
                    barTouchData: BarTouchData(enabled: true),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (double value, TitleMeta meta) {
                            const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                            int index = value.toInt();
                            if (index >= 0 && index < 7) {
                              return SideTitleWidget(
                                meta: meta,
                                child: Text(weekdays[index], style: const TextStyle(fontWeight: FontWeight.bold)),
                              );
                            }
                            return const Text('');
                          },
                        ),
                      ),
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    barGroups: List.generate(7, (index) {
                      return BarChartGroupData(
                        x: index,
                        barRods: [
                          BarChartRodData(
                            toY: stats.weeklyProgress[index],
                            color: theme.primaryColor,
                            width: 16,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(6),
                              topRight: Radius.circular(6),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Subject-wise Performance Pie Chart
              Text(
                'Subject Quiz Distribution',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildSubjectPieChart(theme, stats),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSubjectPieChart(ThemeData theme, UserStats stats) {
    final performance = stats.subjectPerformance;
    
    // Choose chart section values
    final categories = performance.keys.toList();
    final values = performance.values.toList();
    final double sum = values.isEmpty ? 0 : values.reduce((a, b) => a + b);

    if (sum == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(
            'Complete quizzes to see subject distributions!',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontStyle: FontStyle.italic),
          ),
        ),
      );
    }

    final categoryColors = {
      'Programming': Colors.teal,
      'Mathematics': Colors.indigo,
      'Science': Colors.purple,
      'History': Colors.brown,
      'General Knowledge': Colors.blueGrey,
    };

    return Row(
      children: [
        // Pie Chart Circle
        Expanded(
          flex: 4,
          child: SizedBox(
            height: 140,
            child: PieChart(
              PieChartData(
                sectionsSpace: 3,
                centerSpaceRadius: 30,
                sections: categories.map((cat) {
                  final score = performance[cat] ?? 0.0;
                  final percentageOfTotal = sum > 0 ? (score / sum) * 100 : 0.0;
                  return PieChartSectionData(
                    color: categoryColors[cat] ?? Colors.grey,
                    value: score > 0 ? score : 1.0, // fallback
                    title: percentageOfTotal > 0 ? '${percentageOfTotal.toStringAsFixed(0)}%' : '',
                    radius: 40,
                    titleStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
        const SizedBox(width: 20),
        // Legend List
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: categories.map((cat) {
              final score = performance[cat] ?? 0.0;
              final color = categoryColors[cat] ?? Colors.grey;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$cat (${score.toStringAsFixed(0)}%)',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricMiniCard({
    required ThemeData theme,
    required IconData icon,
    required Color color,
    required String title,
    required String value,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withOpacity(0.5)),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTab(BuildContext context, WidgetRef ref, bool isDarkMode) {
    final theme = Theme.of(context);
    final currentLanguage = ref.watch(settingsProvider).language;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'General settings',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          // Theme mode Switch
          Card(
            elevation: 1,
            child: SwitchListTile(
              title: const Text('Dark Mode'),
              subtitle: const Text('Enable battery saving dark backdrop'),
              secondary: Icon(isDarkMode ? Icons.dark_mode : Icons.light_mode, color: theme.primaryColor),
              value: isDarkMode,
              onChanged: (_) {
                ref.read(settingsProvider.notifier).toggleTheme();
              },
            ),
          ),
          const SizedBox(height: 8),

          // Language Selector Dropdown
          Card(
            elevation: 1,
            child: ListTile(
              leading: Icon(Icons.translate, color: theme.primaryColor),
              title: const Text('Language Selection'),
              trailing: DropdownButton<String>(
                value: currentLanguage,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: 'en', child: Text('English (EN)')),
                  DropdownMenuItem(value: 'ta', child: Text('தமிழ் (TA)')),
                  DropdownMenuItem(value: 'hi', child: Text('हिन्दी (HI)')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    ref.read(settingsProvider.notifier).setLanguage(val);
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 28),

          // Backup & Restore
          Text(
            'Backup & Transfer Data',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final jsonStr = ref.read(flashcardSetsProvider.notifier).exportToJSON();
                    _showExportDialog(jsonStr);
                  },
                  icon: const Icon(Icons.upload),
                  label: const Text('Export JSON'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _showImportDialog,
                  icon: const Icon(Icons.download),
                  label: const Text('Import JSON'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),

          // Logout Action Button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () {
                ref.read(authProvider.notifier).signOut();
              },
              icon: const Icon(Icons.logout, color: Colors.white),
              label: const Text('Sign Out', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
