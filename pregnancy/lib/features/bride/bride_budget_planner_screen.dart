import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// Bridal wedding budget planner — Firebase-backed total, breakdown & expenses.
class BrideBudgetPlannerScreen extends StatefulWidget {
  const BrideBudgetPlannerScreen({
    super.key,
    this.journeyId = 'bride',
  });

  final String journeyId;

  @override
  State<BrideBudgetPlannerScreen> createState() =>
      _BrideBudgetPlannerScreenState();
}

class _BrideBudgetPlannerScreenState extends State<BrideBudgetPlannerScreen> {
  static const _bg = Color(0xFFFFF5F7);
  static const _defaultTotal = 1200000;

  bool _loading = true;
  int _totalBudget = _defaultTotal;
  List<_BudgetItem> _items = [];

  int get _spent => _items.fold<int>(0, (sum, item) => sum + item.amount);

  int get _remaining => _totalBudget - _spent;

  double get _progress =>
      _totalBudget <= 0 ? 0 : (_spent / _totalBudget).clamp(0.0, 1.0);

  String get _currency => UserPreferences.instance.region.currencyCode;

  String _money(int amount) {
    final abs = amount.abs();
    final formatted = UserPreferences.instance.region.formatMoney('$abs');
    if (amount < 0) return '-$formatted';
    return formatted;
  }

  List<_BudgetItem> _defaultItems() => [
    _BudgetItem(
          id: 'venue',
      title: 'Venue',
          iconKey: 'venue',
          amount: 0,
    ),
    _BudgetItem(
          id: 'outfit',
      title: 'Outfit & Jewelry',
          iconKey: 'outfit',
          amount: 0,
    ),
    _BudgetItem(
          id: 'photography',
      title: 'Photography',
          iconKey: 'photo',
          amount: 0,
    ),
    _BudgetItem(
          id: 'catering',
      title: 'Catering',
          iconKey: 'catering',
          amount: 0,
    ),
    _BudgetItem(
          id: 'decor',
      title: 'Decor & Flowers',
          iconKey: 'decor',
          amount: 0,
    ),
    _BudgetItem(
          id: 'invites',
      title: 'Invitations & Gifts',
          iconKey: 'gifts',
          amount: 0,
    ),
    _BudgetItem(
          id: 'others',
      title: 'Others',
          iconKey: 'other',
          amount: 0,
        ),
      ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getBudgetPlan(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;

      final total = (data['totalBudget'] as num?)?.toInt();
      final raw = data['expenses'];
      final items = <_BudgetItem>[];
      if (raw is List) {
        for (final entry in raw) {
          if (entry is! Map) continue;
          final map = Map<String, dynamic>.from(entry);
          final item = _BudgetItem.fromMap(map);
          if (item.id.isNotEmpty && item.title.isNotEmpty) {
            items.add(item);
          }
        }
      }

      setState(() {
        _totalBudget = total ?? _defaultTotal;
        _items = items.isEmpty ? _defaultItems() : items;
        _loading = false;
      });

      // Persist defaults once so first visit seeds Firebase/local.
      if (items.isEmpty || total == null) {
        await _persist();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _items = _defaultItems();
        _loading = false;
      });
    }
  }

  Future<void> _persist() async {
    try {
      await UserRepository.instance.saveBudgetPlan(
        journeyId: widget.journeyId,
        totalBudget: _totalBudget,
        expenses: _items.map((e) => e.toMap()).toList(),
      );
    } catch (_) {}
  }

  Future<void> _editTotalBudget() async {
    final saved = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditTotalBudgetSheet(
        initialTotal: _totalBudget,
        currency: _currency,
        inputDecoration: _inputDecoration,
      ),
    );

    if (saved == null || !mounted) return;
    setState(() => _totalBudget = saved);
    await _persist();
  }

  Future<void> _addOrEditExpense({_BudgetItem? existing}) async {
    final result = await showModalBottomSheet<_ExpenseDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ExpenseEditorSheet(
        existing: existing,
        currency: _currency,
        inputDecoration: _inputDecoration,
      ),
    );

    if (result == null || !mounted) return;

      setState(() {
      if (existing == null) {
        _items = [
          ..._items,
          _BudgetItem(
            id: 'exp_${DateTime.now().millisecondsSinceEpoch}',
            title: result.title,
            iconKey: result.iconKey,
            amount: result.amount,
          ),
        ];
      } else {
        final i = _items.indexWhere((e) => e.id == existing.id);
        if (i != -1) {
          _items[i] = existing.copyWith(
            title: result.title,
            iconKey: result.iconKey,
            amount: result.amount,
          );
          _items = List.of(_items);
        }
      }
    });
    await _persist();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          existing == null ? 'Expense saved to your budget' : 'Expense updated',
        ),
      ),
    );
  }

  Future<void> _deleteExpense(_BudgetItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove expense?'),
        content: Text('Remove “${item.title}” from your budget breakdown?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _items = _items.where((e) => e.id != item.id).toList());
    await _persist();
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.softPink,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.mistPink),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.mistPink),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.magenta, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pct = (_progress * 100).round();
    final overBudget = _remaining < 0;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textDark,
        title: const Text(
          'Budget Planner',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: 'Edit total budget',
            onPressed: _loading ? null : _editTotalBudget,
            icon: const Icon(Icons.edit_outlined),
            color: AppColors.textDark,
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.magenta,
              ),
            )
          : Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              children: [
                      GestureDetector(
                        onTap: _editTotalBudget,
                        child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 16, 8, 16),
                  decoration: BoxDecoration(
                    color: AppColors.softPink,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.mistPink),
                  ),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Total Budget',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _money(_totalBudget),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                        const SizedBox(height: 4),
                                        const Text(
                                          'Tap to edit total',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.magenta,
                                            fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Image.asset(
                            'assets/images/bride_budget_coins.png',
                            width: 96,
                            height: 96,
                            fit: BoxFit.contain,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                                      'Spent: ${_money(_spent)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          Text(
                            '$pct%',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                                  value: _totalBudget <= 0
                                      ? 0
                                      : _progress.clamp(0.05, 1.0),
                          minHeight: 10,
                          backgroundColor: AppColors.ringPink,
                                  color: overBudget
                                      ? const Color(0xFFD45A5A)
                                      : AppColors.magenta,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Icon(
                                    overBudget
                                        ? Icons.warning_amber_rounded
                                        : Icons.savings_outlined,
                                    size: 16,
                                    color: overBudget
                                        ? const Color(0xFFD45A5A)
                                        : AppColors.iconHealth,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      overBudget
                                          ? 'Over budget by ${_money(_remaining.abs())}'
                                          : 'Remaining: ${_money(_remaining)}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: overBudget
                                            ? const Color(0xFFD45A5A)
                                            : AppColors.iconHealth,
                                      ),
                        ),
                      ),
                    ],
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 22),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                  'Budget Breakdown',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                              ),
                            ),
                          ),
                          Text(
                            '${_items.length} items',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tap to edit · long-press to remove',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                      if (_items.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.mistPink),
                          ),
                          child: const Text(
                            'No expenses yet. Add your first category below.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        )
                      else
                for (final item in _items) ...[
                  _BreakdownRow(
                    item: item,
                            percent: _totalBudget <= 0
                        ? 0
                                : ((item.amount / _totalBudget) * 100)
                                    .round()
                                    .clamp(0, 999),
                    money: _money(item.amount),
                            onTap: () => _addOrEditExpense(existing: item),
                            onLongPress: () => _deleteExpense(item),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: SizedBox(
                width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _addOrEditExpense(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text(
                    'Add New Expense',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetItem {
  _BudgetItem({
    required this.id,
    required this.title,
    required this.iconKey,
    required this.amount,
  });

  final String id;
  final String title;
  final String iconKey;
  final int amount;

  static const iconKeys = [
    'venue',
    'outfit',
    'photo',
    'catering',
    'decor',
    'gifts',
    'other',
    'shopping',
    'travel',
    'beauty',
    'music',
  ];

  static IconData iconFor(String key) => switch (key) {
        'venue' => Icons.account_balance_outlined,
        'outfit' => Icons.checkroom_outlined,
        'photo' => Icons.camera_alt_outlined,
        'catering' => Icons.restaurant_outlined,
        'decor' => Icons.local_florist_outlined,
        'gifts' => Icons.card_giftcard_outlined,
        'shopping' => Icons.shopping_bag_outlined,
        'travel' => Icons.flight_outlined,
        'beauty' => Icons.spa_outlined,
        'music' => Icons.music_note_outlined,
        _ => Icons.more_horiz_rounded,
      };

  IconData get icon => iconFor(iconKey);

  _BudgetItem copyWith({
    String? title,
    String? iconKey,
    int? amount,
  }) {
    return _BudgetItem(
      id: id,
      title: title ?? this.title,
      iconKey: iconKey ?? this.iconKey,
      amount: amount ?? this.amount,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'iconKey': iconKey,
        'amount': amount,
      };

  factory _BudgetItem.fromMap(Map<String, dynamic> map) {
    return _BudgetItem(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? 'Expense').toString(),
      iconKey: (map['iconKey'] ?? 'other').toString(),
      amount: (map['amount'] as num?)?.toInt() ?? 0,
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.item,
    required this.percent,
    required this.money,
    required this.onTap,
    required this.onLongPress,
  });

  final _BudgetItem item;
  final int percent;
  final String money;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return Material(
        color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.softPink,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.icon, color: AppColors.magenta, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              item.title,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ),
          Text(
            money,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
                width: 40,
            child: Text(
              '$percent%',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
          ),
        ),
      ),
    );
  }
}

class _ExpenseDraft {
  const _ExpenseDraft({
    required this.title,
    required this.amount,
    required this.iconKey,
  });

  final String title;
  final int amount;
  final String iconKey;
}

class _EditTotalBudgetSheet extends StatefulWidget {
  const _EditTotalBudgetSheet({
    required this.initialTotal,
    required this.currency,
    required this.inputDecoration,
  });

  final int initialTotal;
  final String currency;
  final InputDecoration Function(String hint) inputDecoration;

  @override
  State<_EditTotalBudgetSheet> createState() => _EditTotalBudgetSheetState();
}

class _EditTotalBudgetSheetState extends State<_EditTotalBudgetSheet> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.initialTotal > 0 ? '${widget.initialTotal}' : '',
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SheetScaffold(
      title: 'Set total budget',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _ctrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: widget.inputDecoration(
              'Total budget (${widget.currency})',
            ),
          ),
          const SizedBox(height: 16),
          _PrimaryButton(
            label: 'Save budget',
            onPressed: () {
              final value = int.tryParse(_ctrl.text.trim());
              if (value == null) return;
              Navigator.pop(context, value);
            },
          ),
        ],
      ),
    );
  }
}

class _ExpenseEditorSheet extends StatefulWidget {
  const _ExpenseEditorSheet({
    required this.existing,
    required this.currency,
    required this.inputDecoration,
  });

  final _BudgetItem? existing;
  final String currency;
  final InputDecoration Function(String hint) inputDecoration;

  @override
  State<_ExpenseEditorSheet> createState() => _ExpenseEditorSheetState();
}

class _ExpenseEditorSheetState extends State<_ExpenseEditorSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late String _iconKey;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleCtrl = TextEditingController(text: existing?.title ?? '');
    _amountCtrl = TextEditingController(
      text: existing != null && existing.amount > 0 ? '${existing.amount}' : '',
    );
    _iconKey = existing?.iconKey ?? 'shopping';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SheetScaffold(
      title: widget.existing == null ? 'Add expense' : 'Edit expense',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _titleCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: widget.inputDecoration('Category name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: widget.inputDecoration('Amount (${widget.currency})'),
          ),
          const SizedBox(height: 14),
          const Text(
            'Icon',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final key in _BudgetItem.iconKeys)
                GestureDetector(
                  onTap: () => setState(() => _iconKey = key),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _iconKey == key
                          ? AppColors.magenta.withValues(alpha: 0.14)
                          : AppColors.softPink,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _iconKey == key
                            ? AppColors.magenta
                            : AppColors.mistPink,
                      ),
                    ),
                    child: Icon(
                      _BudgetItem.iconFor(key),
                      size: 20,
                      color: AppColors.magenta,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          _PrimaryButton(
            label: widget.existing == null ? 'Save expense' : 'Update expense',
            onPressed: () {
              final title = _titleCtrl.text.trim();
              final amount = int.tryParse(_amountCtrl.text.trim());
              if (title.isEmpty || amount == null || amount < 0) return;
              Navigator.pop(
                context,
                _ExpenseDraft(
                  title: title,
                  amount: amount,
                  iconKey: _iconKey,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SheetScaffold extends StatelessWidget {
  const _SheetScaffold({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottomInset),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Material(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.mistPink,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.magenta,
          foregroundColor: AppColors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
