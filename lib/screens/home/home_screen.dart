import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/flashcards_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/gradient_background.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final userProfile = ref.watch(authProvider).value;
    final allSetsAsync = ref.watch(flashcardSetsProvider);
    final filteredSets = ref.watch(filteredFlashcardSetsProvider);
    final selectedCategory = ref.watch(categoryFilterProvider);
    
    // Count total flashcards across all sets
    final int totalCardsCount = allSetsAsync.maybeWhen(
      data: (sets) => sets.fold(0, (sum, set) => sum + set.cards.length),
      orElse: () => 0,
    );

    final categories = ['All', 'Programming', 'Mathematics', 'Science', 'History', 'General Knowledge'];

    return GradientBackground(
      appBar: AppBar(
        title: Text(
          'FlashMaster',
          style: theme.appBarTheme.titleTextStyle?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: () => context.go('/profile'),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome header area
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${context.tr('welcome', ref)},',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  userProfile?.displayName ?? 'Scholar',
                  style: const TextStyle(
                    fontSize: 28,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          // Dashboard stats cards block
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                // Streak Card
                Expanded(
                  child: _buildStatCard(
                    context: context,
                    icon: Icons.local_fire_department,
                    iconColor: Colors.orangeAccent,
                    value: '${userProfile?.dailyStreak ?? 0}',
                    label: context.tr('daily_streak', ref),
                  ),
                ),
                const SizedBox(width: 12),
                // Total Cards Card
                Expanded(
                  child: _buildStatCard(
                    context: context,
                    icon: Icons.layers,
                    iconColor: Colors.blueAccent,
                    value: '$totalCardsCount',
                    label: context.tr('total_cards', ref),
                  ),
                ),
                const SizedBox(width: 12),
                // Quizzes Completed Card
                Expanded(
                  child: _buildStatCard(
                    context: context,
                    icon: Icons.emoji_events,
                    iconColor: Colors.amber,
                    value: '${userProfile?.totalQuizzesCompleted ?? 0}',
                    label: context.tr('quizzes_done', ref),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Main body content container with white/dark rounded panel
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
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Search Bar
                      TextField(
                        onChanged: (val) => ref.read(searchQueryProvider.notifier).state = val,
                        decoration: InputDecoration(
                          hintText: context.tr('search_sets', ref),
                          prefixIcon: const Icon(Icons.search, size: 22),
                          filled: true,
                          fillColor: theme.brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.grey.shade100,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide(color: theme.primaryColor.withOpacity(0.3), width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Categories Section Title
                      Text(
                        context.tr('categories', ref),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Category Chips List (Horizontal)
                      SizedBox(
                        height: 42,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: categories.length,
                          itemBuilder: (context, index) {
                            final catName = categories[index];
                            final isSelected = selectedCategory == catName;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(catName),
                                selected: isSelected,
                                onSelected: (val) {
                                  if (val) {
                                    ref.read(categoryFilterProvider.notifier).state = catName;
                                  }
                                },
                                selectedColor: theme.primaryColor,
                                labelStyle: TextStyle(
                                  color: isSelected ? Colors.white : theme.colorScheme.onSurface,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Flashcard sets grid or list
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Flashcard Sets',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.go('/flashcards'),
                            child: const Text('View All'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      if (filteredSets.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Column(
                              children: [
                                Icon(Icons.style_outlined, size: 64, color: Colors.grey.shade400),
                                const SizedBox(height: 12),
                                Text(
                                  'No flashcard sets found.',
                                  style: TextStyle(color: Colors.grey.shade500),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredSets.length,
                          itemBuilder: (context, index) {
                            final set = filteredSets[index];
                            return _buildSetListTile(context, set);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      elevation: 4,
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            Icon(icon, size: 30, color: iconColor),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetListTile(BuildContext context, dynamic set) {
    final theme = Theme.of(context);
    
    // Choose category color
    Color categoryColor;
    switch (set.category) {
      case 'Programming':
        categoryColor = Colors.teal;
        break;
      case 'Mathematics':
        categoryColor = Colors.indigo;
        break;
      case 'Science':
        categoryColor = Colors.purple;
        break;
      case 'History':
        categoryColor = Colors.brown;
        break;
      default:
        categoryColor = Colors.blueGrey;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1.5,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go('/flashcards/study/${set.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Category tag/avatar
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: categoryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.style,
                  color: categoryColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              // Name and count
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      set.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      set.description.isNotEmpty ? set.description : 'No description provided',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Play/arrow actions
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: categoryColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${set.cards.length} Cards',
                      style: TextStyle(
                        fontSize: 11,
                        color: categoryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      IconButton(
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.play_circle_fill, color: Colors.green, size: 24),
                        onPressed: () => context.go('/flashcards/study/${set.id}'),
                        tooltip: 'Study',
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                        icon: Icon(Icons.assignment, color: theme.primaryColor, size: 24),
                        onPressed: () => context.go('/quiz/play/${set.id}/mcq'), // Go straight to MCQ quiz
                        tooltip: 'Take Quiz',
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
