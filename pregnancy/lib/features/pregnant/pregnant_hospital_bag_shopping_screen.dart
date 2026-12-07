import 'package:flutter/material.dart';

abstract final class _ShopPeach {
  static const bgTop = Color(0xFFFFE8DC);
  static const cream = Color(0xFFFFF9F5);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const ink = Color(0xFF4A2A24);
  static const muted = Color(0xFF8A6A62);
  static const white = Colors.white;
  static const border = Color(0xFFFFD2C2);
  static const soft = Color(0xFFFFF0E8);
}

class _ShopItem {
  _ShopItem(this.label);

  final String label;
  bool bought = false;
  bool added = false;
}

class PregnantHospitalBagShoppingScreen extends StatefulWidget {
  const PregnantHospitalBagShoppingScreen({super.key, this.forBaby = false});

  final bool forBaby;

  @override
  State<PregnantHospitalBagShoppingScreen> createState() =>
      _PregnantHospitalBagShoppingScreenState();
}

class _PregnantHospitalBagShoppingScreenState
    extends State<PregnantHospitalBagShoppingScreen> {
  final _controller = TextEditingController();

  late final List<_ShopItem> _suggestions = widget.forBaby
      ? [
          _ShopItem('Newborn diapers (size N)'),
          _ShopItem('Baby wipes'),
          _ShopItem('Onesies (0–3 months)'),
          _ShopItem('Swaddle blankets'),
          _ShopItem('Baby hat & mittens'),
          _ShopItem('Going-home outfit'),
          _ShopItem('Diaper cream'),
          _ShopItem('Soft receiving blankets'),
        ]
      : [
          _ShopItem('Maternity pads'),
          _ShopItem('Nursing bras'),
          _ShopItem('Comfortable nightgowns'),
          _ShopItem('Slippers'),
          _ShopItem('Lip balm'),
          _ShopItem('Phone charger / power bank'),
          _ShopItem('Snacks for labor'),
          _ShopItem('Large water bottle'),
        ];

  final List<_ShopItem> _custom = [];

  List<_ShopItem> get _allItems => [..._suggestions, ..._custom];

  int get _boughtCount => _allItems.where((item) => item.bought).length;
  int get _toBuyCount => _allItems.where((item) => !item.bought).length;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _addCustom() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _custom.add(_ShopItem(text));
      _controller.clear();
    });
  }

  void _finish() {
    final addedLabels = _allItems
        .where((item) => item.added || item.bought)
        .map((item) => item.label)
        .toList();
    Navigator.of(context).pop(addedLabels);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _ShopPeach.cream,
      appBar: AppBar(
        backgroundColor: _ShopPeach.bgTop,
        elevation: 0,
        foregroundColor: _ShopPeach.ink,
        centerTitle: true,
        title: Text(
          widget.forBaby ? 'Baby shopping list' : 'Mom shopping list',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton(
            onPressed: _finish,
            child: const Text(
              'Add to bag',
              style: TextStyle(
                color: _ShopPeach.magenta,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_ShopPeach.bgTop, _ShopPeach.cream, _ShopPeach.cream],
            stops: [0, 0.18, 1],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _ShopPeach.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _ShopPeach.border),
              ),
              child: Text(
                'Mark what you still need. Tap “Add to bag” to put selected items on your hospital checklist.',
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: _ShopPeach.muted,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _StatPill(label: 'To buy', value: '$_toBuyCount'),
                const SizedBox(width: 8),
                _StatPill(label: 'Bought', value: '$_boughtCount'),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Add your own item…',
                filled: true,
                fillColor: _ShopPeach.white,
                suffixIcon: IconButton(
                  onPressed: _addCustom,
                  icon: const Icon(Icons.add_circle_rounded,
                      color: _ShopPeach.magenta),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _ShopPeach.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _ShopPeach.border),
                ),
              ),
              onSubmitted: (_) => _addCustom(),
            ),
            const SizedBox(height: 14),
            for (final item in _allItems) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: _ShopPeach.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _ShopPeach.border),
                ),
                child: CheckboxListTile(
                  value: item.added || item.bought,
                  activeColor: _ShopPeach.magenta,
                  title: Text(
                    item.label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _ShopPeach.ink,
                      decoration:
                          item.bought ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: item.bought
                      ? const Text(
                          'Already have',
                          style: TextStyle(
                            fontSize: 12,
                            color: _ShopPeach.muted,
                          ),
                        )
                      : null,
                  secondary: IconButton(
                    tooltip: item.bought ? 'Need to buy' : 'I already have this',
                    onPressed: () => setState(() {
                      item.bought = !item.bought;
                      if (item.bought) item.added = true;
                    }),
                    icon: Icon(
                      item.bought
                          ? Icons.check_circle_rounded
                          : Icons.storefront_outlined,
                      color: item.bought ? _ShopPeach.coral : _ShopPeach.muted,
                    ),
                  ),
                  onChanged: (v) => setState(() {
                    item.added = v == true;
                    if (item.added == false) item.bought = false;
                  }),
                ),
              ),
            ],
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _finish,
                style: FilledButton.styleFrom(
                  backgroundColor: _ShopPeach.magenta,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Add selected to hospital bag',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: _ShopPeach.soft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _ShopPeach.muted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _ShopPeach.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
