import 'dart:ui';
import 'package:flutter/material.dart';
import '../main.dart';
import '../models/models.dart';
import '../services/services.dart';
import '../widgets/skeleton.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/m3_rating_bar.dart';
import '../l10n/app_localizations.dart';
import '../utils/modal_insets.dart';

class ReviewPage extends StatefulWidget {
  const ReviewPage({
    super.key,
    required this.placeName,
    required this.locationId,
  });

  final String placeName;
  final String locationId;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  final ReviewService _reviewService = ReviewService();
  final UserService _userService = UserService();
  List<Review> _reviews = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedFilter = '最新';
  String _selectedSort = '最新';
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _loadReviews();
  }

  Future<void> _loadCurrentUser() async {
    final response = await _userService.getCurrentUser();
    if (!mounted || !response.success || response.data == null) return;
    setState(() {
      _currentUserId = response.data!.id;
    });
  }

  Future<void> _loadReviews() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await _reviewService.getLocationReviews(
      widget.locationId,
      sort: _selectedSort == '最热' ? 'hot' : 'latest',
    );
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      if (response.success) {
        _reviews = response.data ?? [];
      } else {
        _errorMessage = context.l10n.tr('label_load_failed');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final useGlass = AppThemeScope.of(context).useGlassEffect;
    final filtered = _applyFilter(_reviews);
    final sorted = _applySort(filtered);
    final summary = _buildSummary(_reviews);

    return Scaffold(
      appBar: useGlass
          ? GlassAppBar(
              title: Text(context.l10n.tr('title_review')),
              centerTitle: true,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton.tonal(
                    onPressed: _openWriteReviewSheet,
                    child: Text(context.l10n.tr('label_write_review')),
                  ),
                ),
              ],
            )
          : AppBar(
              title: Text(context.l10n.tr('title_review')),
              centerTitle: true,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton.tonal(
                    onPressed: _openWriteReviewSheet,
                    child: Text(context.l10n.tr('label_write_review')),
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openWriteReviewSheet,
        child: const Icon(Icons.edit),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _PlaceHeader(placeName: widget.placeName, total: summary.total),
          const SizedBox(height: 12),
          _RatingSummary(
            colorScheme: colorScheme,
            average: summary.average,
            total: summary.total,
            distribution: summary.distribution,
          ),
          const SizedBox(height: 16),
          _CategoryScores(colorScheme: colorScheme),
          const SizedBox(height: 16),
          _FilterChips(
            colorScheme: colorScheme,
            selected: _selectedFilter,
            onSelected: (value) {
              setState(() {
                _selectedFilter = value;
              });
            },
          ),
          const SizedBox(height: 12),
          _SortChips(
            colorScheme: colorScheme,
            selected: _selectedSort,
            onSelected: (value) {
              setState(() {
                _selectedSort = value;
              });
              _loadReviews();
            },
          ),
          const SizedBox(height: 12),
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  const SkeletonBox(height: 120, borderRadius: 16),
                  const SizedBox(height: 16),
                  Row(
                    children: const [
                      Expanded(
                          child: SkeletonBox(height: 86, borderRadius: 16)),
                      SizedBox(width: 8),
                      Expanded(
                          child: SkeletonBox(height: 86, borderRadius: 16)),
                      SizedBox(width: 8),
                      Expanded(
                          child: SkeletonBox(height: 86, borderRadius: 16)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ...List.generate(
                    3,
                    (index) => const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: SkeletonBox(height: 140, borderRadius: 16),
                    ),
                  ),
                ],
              ),
            )
          else if (_errorMessage != null)
            Center(
              child: Column(
                children: [
                  Text(_errorMessage!,
                      style: TextStyle(color: colorScheme.error)),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _loadReviews,
                    child: Text(context.l10n.tr('label_retry')),
                  ),
                ],
              ),
            )
          else if (sorted.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(context.l10n.tr('label_no_reviews')),
              ),
            )
          else
            ...sorted.map((review) => _ReviewCard(
                  review: review,
                  canManage:
                      _currentUserId != null && review.userId == _currentUserId,
                  onLike: _handleLike,
                  onReport: _handleReport,
                  onEdit: _openEditReviewSheet,
                  onDelete: _handleDelete,
                )),
        ],
      ),
    );
  }

  List<Review> _applyFilter(List<Review> reviews) {
    switch (_selectedFilter) {
      case '有图':
        return reviews.where((item) => item.photos.isNotEmpty).toList();
      case '差评':
        return reviews.where((item) => item.rating <= 2.5).toList();
      case '好评':
        return reviews.where((item) => item.rating >= 4.5).toList();
      default:
        return reviews;
    }
  }

  ReviewSummary _buildSummary(List<Review> reviews) {
    if (reviews.isEmpty) {
      return const ReviewSummary(
          average: 0, total: 0, distribution: [0, 0, 0, 0, 0]);
    }
    final total = reviews.length;
    final sum = reviews.fold<double>(0, (prev, item) => prev + item.rating);
    final average = sum / total;
    final distribution = List<int>.filled(5, 0);
    for (final review in reviews) {
      final index = review.rating.round().clamp(1, 5) - 1;
      distribution[index] += 1;
    }
    return ReviewSummary(
      average: average,
      total: total,
      distribution: distribution,
    );
  }

  List<Review> _applySort(List<Review> reviews) {
    final sorted = List<Review>.from(reviews);
    if (_selectedSort == '最热') {
      sorted.sort((a, b) => b.likeCount.compareTo(a.likeCount));
    } else {
      sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return sorted;
  }

  void _openWriteReviewSheet() {
    ModalInsetsController.push();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _WriteReviewSheet(
        placeName: widget.placeName,
        onSubmit: _handleSubmit,
        submitLabel: context.l10n.tr('label_submit'),
      ),
    ).whenComplete(ModalInsetsController.pop);
  }

  void _openEditReviewSheet(Review review) {
    ModalInsetsController.push();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _WriteReviewSheet(
        placeName: widget.placeName,
        initialDraft: ReviewDraft(
          placeName: widget.placeName,
          rating: review.rating.round().clamp(1, 5),
          content: review.comment ?? '',
          imagePlaceholders: List<String>.from(review.photos),
        ),
        submitLabel: context.l10n.tr('label_update_review'),
        onSubmit: (draft) => _handleUpdate(review.id, draft),
      ),
    ).whenComplete(ModalInsetsController.pop);
  }

  Future<bool> _handleSubmit(ReviewDraft draft) async {
    final response = await _reviewService.createReview(
      locationId: widget.locationId,
      rating: draft.rating.toDouble(),
      comment: draft.content,
      photos: draft.imagePlaceholders,
    );

    if (!mounted) return false;

    if (response.success && response.data != null) {
      setState(() {
        _reviews = [response.data!, ..._reviews];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.tr('label_review_submitted'))),
      );
      return true;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            response.message ?? context.l10n.tr('label_review_submit_failed')),
      ),
    );
    return false;
  }

  Future<bool> _handleUpdate(String reviewId, ReviewDraft draft) async {
    final response = await _reviewService.updateReview(
      reviewId: reviewId,
      rating: draft.rating.toDouble(),
      comment: draft.content,
      photos: draft.imagePlaceholders,
    );
    if (!mounted) return false;

    if (response.success && response.data != null) {
      setState(() {
        _reviews = _reviews.map((item) {
          if (item.id != reviewId) return item;
          return response.data!;
        }).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.tr('label_review_updated'))),
      );
      return true;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            response.message ?? context.l10n.tr('label_review_update_failed')),
      ),
    );
    return false;
  }

  Future<void> _handleLike(Review review) async {
    final nextLiked = !review.isLiked;
    final response =
        await _reviewService.toggleLike(review.id, liked: nextLiked);
    if (!mounted || !response.success) return;
    setState(() {
      _reviews = _reviews.map((item) {
        if (item.id != review.id) return item;
        return Review(
          id: item.id,
          locationId: item.locationId,
          userId: item.userId,
          userName: item.userName,
          userAvatarUrl: item.userAvatarUrl,
          rating: item.rating,
          comment: item.comment,
          photos: item.photos,
          createdAt: item.createdAt,
          likeCount: nextLiked
              ? item.likeCount + 1
              : (item.likeCount - 1).clamp(0, 9999),
          isLiked: nextLiked,
        );
      }).toList();
    });
  }

  Future<void> _handleReport(Review review) async {
    final response = await _reviewService.reportReview(review.id);
    if (!mounted || !response.success) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.tr('label_report_submitted'))),
    );
  }

  Future<void> _handleDelete(Review review) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(context.l10n.tr('label_delete_review')),
          content: Text(context.l10n.tr('label_delete_review_confirm')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(context.l10n.tr('label_cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(context.l10n.tr('label_confirm')),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    final response = await _reviewService.deleteReview(review.id);
    if (!mounted) return;
    if (response.success) {
      setState(() {
        _reviews.removeWhere((item) => item.id == review.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.tr('label_review_deleted'))),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            response.message ?? context.l10n.tr('label_review_delete_failed')),
      ),
    );
  }
}

class ReviewSummary {
  const ReviewSummary({
    required this.average,
    required this.total,
    required this.distribution,
  });

  final double average;
  final int total;
  final List<int> distribution;
}

class _PlaceHeader extends StatelessWidget {
  const _PlaceHeader({required this.placeName, required this.total});

  final String placeName;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(Icons.place_outlined, color: colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            placeName,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          '$total ${context.l10n.tr('label_review_count_suffix')}',
          style: TextStyle(
            fontSize: 12,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.review,
    required this.canManage,
    required this.onLike,
    required this.onReport,
    required this.onEdit,
    required this.onDelete,
  });

  final Review review;
  final bool canManage;
  final ValueChanged<Review> onLike;
  final ValueChanged<Review> onReport;
  final ValueChanged<Review> onEdit;
  final ValueChanged<Review> onDelete;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      color: colorScheme.surfaceContainer,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: colorScheme.primaryContainer,
                  child:
                      Icon(Icons.person, color: colorScheme.onPrimaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        review.userName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatTime(context, review.createdAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _StarRow(rating: review.rating),
                    if (canManage)
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert,
                          size: 20,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        onSelected: (value) {
                          if (value == 'edit') {
                            onEdit(review);
                          } else if (value == 'delete') {
                            onDelete(review);
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem<String>(
                            value: 'edit',
                            child: Text(context.l10n.tr('label_edit_review')),
                          ),
                          PopupMenuItem<String>(
                            value: 'delete',
                            child: Text(context.l10n.tr('label_delete_review')),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              review.comment ?? '',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: colorScheme.onSurface,
              ),
            ),
            if (review.photos.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: List.generate(
                  review.photos.length.clamp(0, 3),
                  (index) => Padding(
                    padding: EdgeInsets.only(
                        right: index == review.photos.length - 1 ? 0 : 10),
                    child: _ImagePlaceholder(colorScheme: colorScheme),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => onLike(review),
                  icon: Icon(
                    review.isLiked
                        ? Icons.thumb_up
                        : Icons.thumb_up_alt_outlined,
                    size: 18,
                  ),
                  label: Text(
                    '${context.l10n.tr('label_like')} (${review.likeCount})',
                  ),
                ),
                const Spacer(),
                if (!canManage)
                  TextButton.icon(
                    onPressed: () => onReport(review),
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: Text(context.l10n.tr('label_report')),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(BuildContext context, DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}${context.l10n.tr('label_minutes_ago')}';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}${context.l10n.tr('label_hours_ago')}';
    }
    return '${diff.inDays}${context.l10n.tr('label_days_ago')}';
  }
}

class _RatingSummary extends StatelessWidget {
  const _RatingSummary({
    required this.colorScheme,
    required this.average,
    required this.total,
    required this.distribution,
  });

  final ColorScheme colorScheme;
  final double average;
  final int total;
  final List<int> distribution;

  @override
  Widget build(BuildContext context) {
    final totalCount = total == 0 ? 1 : total;
    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  average.toStringAsFixed(1),
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                _StarRow(rating: average),
                const SizedBox(height: 6),
                Text(
                  '$total ${context.l10n.tr('label_review_count_suffix')}',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                children: List.generate(5, (index) {
                  final star = 5 - index;
                  final count =
                      distribution.length >= star ? distribution[star - 1] : 0;
                  final value = count / totalCount;
                  return _RatingBarRow(star: star, value: value);
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingBarRow extends StatelessWidget {
  const _RatingBarRow({required this.star, required this.value});

  final int star;
  final double value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 16,
            child: Text(
              star.toString(),
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 8,
                backgroundColor: colorScheme.surfaceVariant,
                valueColor: AlwaysStoppedAnimation(colorScheme.primary),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 36,
            child: Text(
              '${(value * 100).round()}%',
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryScores extends StatelessWidget {
  const _CategoryScores({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = [
      {
        'title': l10n.tr('label_rating_clean'),
        'score': '4.5',
        'icon': Icons.cleaning_services_outlined
      },
      {
        'title': l10n.tr('label_rating_odor'),
        'score': '3.8',
        'icon': Icons.air_outlined
      },
      {
        'title': l10n.tr('label_rating_facility'),
        'score': '4.2',
        'icon': Icons.handyman_outlined
      },
    ];

    return Row(
      children: items.map((item) {
        return Expanded(
          child: Card(
            color: colorScheme.surfaceContainer,
            elevation: 0,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    item['icon'] as IconData,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item['title'] as String,
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item['score'] as String,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.colorScheme,
    required this.selected,
    required this.onSelected,
  });

  final ColorScheme colorScheme;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final filters = ['最新', '有图', '差评', '好评'];
    String labelFor(String value) {
      switch (value) {
        case '最新':
          return context.l10n.tr('label_filter_latest');
        case '有图':
          return context.l10n.tr('label_filter_with_photos');
        case '差评':
          return context.l10n.tr('label_filter_negative');
        case '好评':
          return context.l10n.tr('label_filter_positive');
        default:
          return value;
      }
    }

    return Wrap(
      spacing: 8,
      children: filters.map((filter) {
        final isSelected = filter == selected;
        return FilterChip(
          selected: isSelected,
          label: Text(labelFor(filter)),
          onSelected: (_) => onSelected(filter),
          showCheckmark: false,
          selectedColor: colorScheme.secondaryContainer,
          backgroundColor: colorScheme.surface,
          labelStyle: TextStyle(
            color: isSelected
                ? colorScheme.onSecondaryContainer
                : colorScheme.onSurfaceVariant,
          ),
          side: BorderSide(
            color: isSelected ? colorScheme.secondary : colorScheme.outline,
          ),
        );
      }).toList(),
    );
  }
}

class _SortChips extends StatelessWidget {
  const _SortChips({
    required this.colorScheme,
    required this.selected,
    required this.onSelected,
  });

  final ColorScheme colorScheme;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final sorts = ['最新', '最热'];
    String labelFor(String value) {
      switch (value) {
        case '最新':
          return context.l10n.tr('label_sort_latest');
        case '最热':
          return context.l10n.tr('label_sort_hot');
        default:
          return value;
      }
    }

    return Wrap(
      spacing: 8,
      children: sorts.map((sort) {
        final isSelected = sort == selected;
        return FilterChip(
          selected: isSelected,
          label: Text(labelFor(sort)),
          onSelected: (_) => onSelected(sort),
          showCheckmark: false,
          selectedColor: colorScheme.primaryContainer,
          backgroundColor: colorScheme.surface,
          labelStyle: TextStyle(
            color: isSelected
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
          ),
          side: BorderSide(
            color: isSelected ? colorScheme.primary : colorScheme.outline,
          ),
        );
      }).toList(),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme.primaryContainer,
            colorScheme.secondaryContainer,
          ],
        ),
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  const _StarRow({required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final filledCount = rating.floor().clamp(0, 5);

    return Row(
      children: List.generate(5, (index) {
        return Icon(
          index < filledCount ? Icons.star : Icons.star_border,
          size: 16,
          color: colorScheme.tertiary,
        );
      }),
    );
  }
}

class _WriteReviewSheet extends StatefulWidget {
  const _WriteReviewSheet({
    required this.placeName,
    required this.onSubmit,
    required this.submitLabel,
    this.initialDraft,
  });

  final String placeName;
  final Future<bool> Function(ReviewDraft draft) onSubmit;
  final String submitLabel;
  final ReviewDraft? initialDraft;

  @override
  State<_WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends State<_WriteReviewSheet> {
  int _rating = 4;
  final TextEditingController _controller = TextEditingController();
  final List<String> _imagePlaceholders = [];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final initialDraft = widget.initialDraft;
    if (initialDraft == null) return;
    _rating = initialDraft.rating;
    _controller.text = initialDraft.content;
    _imagePlaceholders
      ..clear()
      ..addAll(initialDraft.imagePlaceholders);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final useGlass = AppThemeScope.of(context).useGlassEffect;
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: (useGlass
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 34, sigmaY: 34),
                child: _buildSheetBody(context, colorScheme, useGlass),
              )
            : _buildSheetBody(context, colorScheme, useGlass)),
      ),
    );
  }

  Widget _buildSheetBody(
    BuildContext context,
    ColorScheme colorScheme,
    bool useGlass,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: useGlass
            ? colorScheme.surface.withOpacity(0.45)
            : colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.4)),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${context.l10n.tr('label_write_review')} · ${widget.placeName}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.tr('label_overall_score'),
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          M3RatingBar(
            value: _rating.toDouble(),
            onChanged: (value) {
              setState(() {
                _rating = value.round().clamp(1, 5);
              });
            },
            itemSize: 32,
            allowHalf: false,
            activeColor: colorScheme.tertiary,
            inactiveColor: colorScheme.outlineVariant.withOpacity(0.9),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: context.l10n.tr('label_share_experience'),
              filled: true,
              fillColor: colorScheme.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.tr('label_upload_photos'),
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ..._imagePlaceholders.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: _ImagePickedTile(
                    colorScheme: colorScheme,
                    onRemove: () {
                      setState(() {
                        _imagePlaceholders.remove(item);
                      });
                    },
                  ),
                ),
              ),
              _ImagePickerTile(
                colorScheme: colorScheme,
                onTap: () {
                  setState(() {
                    _imagePlaceholders.add(DateTime.now().toString());
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      _isSubmitting ? null : () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(context.l10n.tr('label_cancel')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _isSubmitting
                      ? null
                      : () async {
                          setState(() {
                            _isSubmitting = true;
                          });
                          final success = await widget.onSubmit(
                            ReviewDraft(
                              placeName: widget.placeName,
                              rating: _rating,
                              content: _controller.text.trim(),
                              imagePlaceholders:
                                  List<String>.from(_imagePlaceholders),
                            ),
                          );
                          if (!mounted) return;
                          setState(() {
                            _isSubmitting = false;
                          });
                          if (success) {
                            if (!context.mounted) return;
                            Navigator.of(context).pop();
                          }
                        },
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSubmitting
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.onPrimary,
                          ),
                        )
                      : Text(widget.submitLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ImagePickerTile extends StatelessWidget {
  const _ImagePickerTile({
    required this.colorScheme,
    required this.onTap,
  });

  final ColorScheme colorScheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: colorScheme.surfaceVariant,
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Icon(Icons.add, color: colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class _ImagePickedTile extends StatelessWidget {
  const _ImagePickedTile({
    required this.colorScheme,
    required this.onRemove,
  });

  final ColorScheme colorScheme;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colorScheme.primaryContainer,
                colorScheme.secondaryContainer,
              ],
            ),
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              decoration: BoxDecoration(
                color: colorScheme.surface,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(2),
              child: Icon(Icons.close, size: 14, color: colorScheme.onSurface),
            ),
          ),
        ),
      ],
    );
  }
}

class ReviewDraft {
  ReviewDraft({
    required this.placeName,
    required this.rating,
    required this.content,
    required this.imagePlaceholders,
  });

  final String placeName;
  final int rating;
  final String content;
  final List<String> imagePlaceholders;
}
