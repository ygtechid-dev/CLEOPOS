import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/draft_provider.dart';
import 'package:intl/intl.dart';

const Color primaryColor = Color(0xFF1E3A8A);
const Color surfaceColor = Color(0xFFFFFFFF);
const Color backgroundColor = Color(0xFFF8FAFC);
const Color textPrimary = Color(0xFF0F172A);
const Color textSecondary = Color(0xFF475569);
const Color textTertiary = Color(0xFF94A3B8);
const Color borderColor = Color(0xFFE2E8F0);
const Color successColor = Color(0xFF059669);
const Color errorColor = Color(0xFFDC2626);
const Color warningColor = Color(0xFFF59E0B);
const Color primaryLight = Color(0xFF3B82F6);

class DraftListDialog extends StatefulWidget {
  final Function(DraftTransaction) onDraftSelected;

  const DraftListDialog({
    super.key,
    required this.onDraftSelected,
  });

  @override
  State<DraftListDialog> createState() => _DraftListDialogState();
}

class _DraftListDialogState extends State<DraftListDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DraftProvider>().refresh();
    });
  }

  String _formatCurrency(double amount) {
    return 'Rp ${amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}';
  }

  String _formatDateTime(DateTime dateTime) {
    return DateFormat('dd MMM yyyy, HH:mm').format(dateTime);
  }

  Future<void> _deleteDraft(DraftTransaction draft) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Draft?'),
        content: const Text('Are you sure you want to delete this draft?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final success = await context.read<DraftProvider>().deleteDraft(draft.id);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? 'Draft deleted' : 'Failed to delete draft'),
            backgroundColor: success ? successColor : errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.transparent,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.7,
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildDraftList()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: warningColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.drafts_rounded,
              color: warningColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saved Drafts',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Select a draft to continue',
                  style: TextStyle(
                    fontSize: 13,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, color: textSecondary),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildDraftList() {
    return Consumer<DraftProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: primaryColor),
          );
        }

        if (provider.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline_rounded, size: 64, color: errorColor),
                const SizedBox(height: 16),
                Text(
                  provider.error!,
                  style: const TextStyle(color: errorColor),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => provider.refresh(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          );
        }

        if (provider.drafts.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.inbox_rounded,
                  size: 80,
                  color: textTertiary.withOpacity(0.5),
                ),
                const SizedBox(height: 16),
                const Text(
                  'No Drafts Yet',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Saved drafts will appear here',
                  style: TextStyle(
                    fontSize: 14,
                    color: textTertiary,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: provider.drafts.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final draft = provider.drafts[index];
            return _buildDraftCard(draft);
          },
        );
      },
    );
  }

  Widget _buildDraftCard(DraftTransaction draft) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => widget.onDraftSelected(draft),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: draft.serviceType == 'Cafe'
                          ? successColor.withOpacity(0.1)
                          : primaryLight.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          draft.serviceType == 'Cafe'
                              ? Icons.restaurant_rounded
                              : Icons.content_cut_rounded,
                          size: 14,
                          color: draft.serviceType == 'Cafe'
                              ? successColor
                              : primaryLight,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          draft.serviceType,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: draft.serviceType == 'Cafe'
                                ? successColor
                                : primaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatCurrency(draft.totalAmount),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              if (draft.customerName != null || draft.capsterName != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      if (draft.customerName != null) ...[
                        const Icon(Icons.person_outline_rounded, size: 14, color: textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          draft.customerName!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: textSecondary,
                          ),
                        ),
                        if (draft.capsterName != null) const SizedBox(width: 12),
                      ],
                      if (draft.capsterName != null) ...[
                        const Icon(Icons.cut_rounded, size: 14, color: textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          draft.capsterName!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: borderColor),
                    ),
                    child: Text(
                      '${draft.items.length} items',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      draft.items.map((e) => e.itemName).take(2).join(', ') +
                          (draft.items.length > 2 ? '...' : ''),
                      style: const TextStyle(
                        fontSize: 12,
                        color: textTertiary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              
              Row(
                children: [
                  const Icon(Icons.access_time_rounded, size: 12, color: textTertiary),
                  const SizedBox(width: 4),
                  Text(
                    _formatDateTime(draft.updatedAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: textTertiary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    color: errorColor,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _deleteDraft(draft),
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