import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_colors.dart';
import '../data/pregnancy_weekly_diet_data.dart';

class PregnancyShoppingListScreen extends StatefulWidget {
  const PregnancyShoppingListScreen({super.key});

  @override
  State<PregnancyShoppingListScreen> createState() =>
      _PregnancyShoppingListScreenState();
}

class _PregnancyShoppingListScreenState
    extends State<PregnancyShoppingListScreen> {
  static const _key = 'preg_shopping_checked_v1';

  bool _loading = true;
  final Set<String> _checked = {};

  Map<String, List<String>> get _categories =>
      PregnancyWeeklyDietData.shoppingCategories();

  String _itemKey(String category, String item) => '$category::$item';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_key);
      if (raw != null && raw.isNotEmpty) {
        final list = (jsonDecode(raw) as List).map((e) => e.toString());
        _checked
          ..clear()
          ..addAll(list);
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _persist() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_key, jsonEncode(_checked.toList()));
  }

  void _toggle(String category, String item) {
    final key = _itemKey(category, item);
    setState(() {
      if (_checked.contains(key)) {
        _checked.remove(key);
      } else {
        _checked.add(key);
      }
    });
    _persist();
  }

  int get _totalCount {
    var n = 0;
    for (final items in _categories.values) {
      n += items.length;
    }
    return n;
  }

  int get _doneCount => _checked.length.clamp(0, _totalCount);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          color: AppColors.textDark,
                          iconSize: 18,
                        ),
                        const Expanded(
                          child: Text(
                            'Shopping List',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$_doneCount / $_totalCount checked',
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
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                      children: [
                        for (final entry in _categories.entries) ...[
                          Text(
                            entry.key,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final item in entry.value)
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: CheckboxListTile(
                                value: _checked.contains(
                                  _itemKey(entry.key, item),
                                ),
                                onChanged: (_) => _toggle(entry.key, item),
                                activeColor: AppColors.magenta,
                                title: Text(
                                  item,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    decoration: _checked.contains(
                                      _itemKey(entry.key, item),
                                    )
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                              ),
                            ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
