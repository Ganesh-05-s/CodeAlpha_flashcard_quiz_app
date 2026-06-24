import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flip_card/flip_card.dart';
import 'package:go_router/go_router.dart';
import '../../models/flashcard.dart';
import '../../providers/flashcards_provider.dart';
import '../../providers/auth_provider.dart';

class FlashcardStudyScreen extends ConsumerStatefulWidget {
  final String setId;

  const FlashcardStudyScreen({
    super.key,
    required this.setId,
  });

  @override
  ConsumerState<FlashcardStudyScreen> createState() => _FlashcardStudyScreenState();
}

class _FlashcardStudyScreenState extends ConsumerState<FlashcardStudyScreen> {
  late PageController _pageController;
  int _currentPage = 0;
  int _cardsStudiedThisSession = 0;
  final Set<String> _cardsMarked = {};

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    // Record study session results when leaving
    _recordSessionProgress();
    _pageController.dispose();
    super.dispose();
  }

  void _recordSessionProgress() {
    if (_cardsStudiedThisSession > 0) {
      ref.read(authProvider.notifier).incrementCardsStudied(_cardsStudiedThisSession);
      ref.read(authProvider.notifier).addStudyTime(0.5 * _cardsStudiedThisSession); // 30 seconds per card average
      _cardsStudiedThisSession = 0;
    }
  }

  void _markCardState(String cardId, CardStatus status) {
    ref.read(flashcardSetsProvider.notifier).updateCardStatus(widget.setId, cardId, status);
    
    if (!_cardsMarked.contains(cardId)) {
      _cardsMarked.add(cardId);
      setState(() {
        _cardsStudiedThisSession++;
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(status == CardStatus.known ? 'Marked as Known!' : 'Marked for Revision!'),
        duration: const Duration(milliseconds: 600),
        backgroundColor: status == CardStatus.known ? Colors.green : Colors.orange,
      ),
    );
  }

  void _toggleFavorite(String cardId) {
    ref.read(flashcardSetsProvider.notifier).toggleCardFavorite(widget.setId, cardId);
  }

  void _showCompletionDialog(int total) {
    _recordSessionProgress();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Congratulations! 🎉'),
          content: Text('You have studied all $total flashcards in this set. Your streak and stats have been updated!'),
          actions: [
            TextButton(
              onPressed: () {
                context.pop(); // Close dialog
                context.go('/home'); // Go home
              },
              child: const Text('Go Home'),
            ),
            ElevatedButton(
              onPressed: () {
                context.pop(); // Close dialog
                _pageController.jumpToPage(0);
                setState(() {
                  _currentPage = 0;
                  _cardsMarked.clear();
                });
              },
              child: const Text('Study Again'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final setsAsync = ref.watch(flashcardSetsProvider);

    return setsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, stack) => Scaffold(body: Center(child: Text('Error: $err'))),
      data: (sets) {
        final currentSetIndex = sets.indexWhere((s) => s.id == widget.setId);
        if (currentSetIndex == -1) {
          return const Scaffold(body: Center(child: Text('Flashcard set not found.')));
        }

        final activeSet = sets[currentSetIndex];
        if (activeSet.cards.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: Text(activeSet.name)),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('No cards in this set yet.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => context.go('/flashcards/edit/${activeSet.id}'),
                    child: const Text('Add Cards'),
                  ),
                ],
              ),
            ),
          );
        }

        final totalCards = activeSet.cards.length;
        final progress = (totalCards > 0) ? (_currentPage + 1) / totalCards : 0.0;

        return Scaffold(
          appBar: AppBar(
            title: Text(activeSet.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () {
                  _recordSessionProgress();
                  context.go('/flashcards/edit/${activeSet.id}');
                },
                tooltip: 'Edit Set',
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                // Progress indicator row
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                          valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${_currentPage + 1} / $totalCards',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Swipeable Flashcard Carousel
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (page) {
                      setState(() {
                        _currentPage = page;
                      });
                      // If we finished all pages
                      if (page == totalCards - 1) {
                        // Optional notification
                      }
                    },
                    itemCount: totalCards,
                    itemBuilder: (context, index) {
                      final card = activeSet.cards[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                        child: FlipCard(
                          direction: FlipDirection.HORIZONTAL,
                          front: _buildCardSide(
                            theme: theme,
                            title: 'QUESTION',
                            content: card.question,
                            isFront: true,
                            card: card,
                          ),
                          back: _buildCardSide(
                            theme: theme,
                            title: 'ANSWER',
                            content: card.answer,
                            isFront: false,
                            card: card,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                // Card actions panel
                if (_currentPage < totalCards) ...[
                  Builder(
                    builder: (context) {
                      final currentCard = activeSet.cards[_currentPage];
                      return Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              // Need Revision Button
                              _buildActionButton(
                                icon: Icons.refresh,
                                color: Colors.orange,
                                label: 'Revision',
                                isSelected: currentCard.status == CardStatus.needRevision,
                                onTap: () => _markCardState(currentCard.id, CardStatus.needRevision),
                              ),
                              // Favorite Toggle
                              _buildActionButton(
                                icon: currentCard.isFavorite ? Icons.favorite : Icons.favorite_border,
                                color: Colors.pink,
                                label: 'Favorite',
                                isSelected: currentCard.isFavorite,
                                onTap: () => _toggleFavorite(currentCard.id),
                              ),
                              // Known Button
                              _buildActionButton(
                                icon: Icons.check_circle,
                                color: Colors.green,
                                label: 'I Know It',
                                isSelected: currentCard.status == CardStatus.known,
                                onTap: () => _markCardState(currentCard.id, CardStatus.known),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // Manual Navigation buttons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton.icon(
                                onPressed: _currentPage > 0
                                    ? () {
                                        _pageController.previousPage(
                                          duration: const Duration(milliseconds: 300),
                                          curve: Curves.easeInOut,
                                        );
                                      }
                                    : null,
                                icon: const Icon(Icons.arrow_back),
                                label: const Text('Previous'),
                              ),
                              ElevatedButton.icon(
                                onPressed: () {
                                  if (_currentPage < totalCards - 1) {
                                    _pageController.nextPage(
                                      duration: const Duration(milliseconds: 300),
                                      curve: Curves.easeInOut,
                                    );
                                  } else {
                                    _showCompletionDialog(totalCards);
                                  }
                                },
                                icon: const Icon(Icons.arrow_forward),
                                label: Text(_currentPage == totalCards - 1 ? 'Finish' : 'Next'),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCardSide({
    required ThemeData theme,
    required String title,
    required String content,
    required bool isFront,
    required Flashcard card,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    
    // Gradient definitions for cards based on difficulty
    final List<Color> lightColors;
    final List<Color> darkColors;

    switch (card.difficulty) {
      case CardDifficulty.easy:
        lightColors = isFront
            ? [const Color(0xFF10B981), const Color(0xFF059669)] // Emerald 500 to 600 (Green)
            : [const Color(0xFF059669), const Color(0xFF047857)]; // Emerald 600 to 700 (Green)
        darkColors = isFront
            ? [const Color(0xFF064E3B), const Color(0xFF022C22)] // Deep Emerald to Dark Green
            : [const Color(0xFF065F46), const Color(0xFF022C22)];
        break;
      case CardDifficulty.medium:
        lightColors = isFront
            ? [const Color(0xFFF59E0B), const Color(0xFFD97706)] // Amber 500 to 600 (Yellow)
            : [const Color(0xFFD97706), const Color(0xFFB45309)]; // Amber 600 to 700 (Yellow)
        darkColors = isFront
            ? [const Color(0xFF78350F), const Color(0xFF451A03)] // Deep Amber to Dark Gold
            : [const Color(0xFF92400E), const Color(0xFF451A03)];
        break;
      case CardDifficulty.hard:
        lightColors = isFront
            ? [const Color(0xFFEF4444), const Color(0xFFDC2626)] // Crimson 500 to 600 (Red)
            : [const Color(0xFFDC2626), const Color(0xFFB91C1C)]; // Crimson 600 to 700 (Red)
        darkColors = isFront
            ? [const Color(0xFF7F1D1D), const Color(0xFF450A0A)] // Deep Burgundy to Dark Red
            : [const Color(0xFF991B1B), const Color(0xFF450A0A)];
        break;
    }

    return Card(
      elevation: 6,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark ? darkColors : lightColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            // Floating Background Circles
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.04),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            
            // Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Colors.white.withOpacity(0.6),
                          letterSpacing: 1.5,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          card.difficulty.name.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Center(
                    child: Text(
                      content,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const Spacer(),
                  Center(
                    child: Text(
                      isFront ? 'Tap to reveal answer' : 'Tap to see question',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.5),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        IconButton(
          onPressed: onTap,
          icon: Icon(icon, size: 28),
          color: isSelected ? color : Colors.grey.shade400,
          style: IconButton.styleFrom(
            backgroundColor: isSelected ? color.withOpacity(0.15) : Colors.transparent,
            side: BorderSide(
              color: isSelected ? color : Colors.grey.shade300,
              width: 1.5,
            ),
            padding: const EdgeInsets.all(12),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: isSelected ? color : Colors.grey.shade600,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
