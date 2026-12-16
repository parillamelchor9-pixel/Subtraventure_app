import 'package:flutter/material.dart';

class BaseTenBlocks extends StatelessWidget {
  const BaseTenBlocks({
    super.key,
    required this.tens,
    required this.ones,
    this.onTenTap,
    this.onOneTap,
    this.onAddTen,
    this.onAddOne,
  });
  final int tens, ones;
  final VoidCallback? onTenTap, onOneTap, onAddTen, onAddOne;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: _column('Tens', tens, true, onTenTap, onAddTen)),
      const SizedBox(width: 10),
      Expanded(child: _column('Ones', ones, false, onOneTap, onAddOne)),
    ],
  );

  Widget _column(
    String title,
    int count,
    bool rod,
    VoidCallback? onTap,
    VoidCallback? onAdd,
  ) => DragTarget<int>(
    hitTestBehavior: HitTestBehavior.opaque,
    onWillAcceptWithDetails: (details) =>
        onAdd != null && details.data == (rod ? 10 : 1),
    onAcceptWithDetails: (_) => onAdd?.call(),
    builder: (context, candidates, rejected) => AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      constraints: const BoxConstraints(minHeight: 170),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: candidates.isEmpty
            ? const Color(0xfffffbef)
            : const Color(0xffd3f3d1),
        border: Border.all(color: const Color(0xffe6c888), width: 2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            '$title: $count',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 5,
            runSpacing: 8,
            children: List.generate(
              count,
              (i) => Semantics(
                key: ValueKey('${rod ? 'ten' : 'one'}:$i'),
                label: rod ? 'Tens rod ${i + 1}' : 'One cube ${i + 1}',
                button: onTap != null,
                child: GestureDetector(
                  onTap: onTap,
                  child: BlockPiece(rod: rod),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class BlockPiece extends StatelessWidget {
  const BlockPiece({super.key, required this.rod});
  final bool rod;
  @override
  Widget build(BuildContext context) => Container(
    width: rod ? 23 : 25,
    height: rod ? 94 : 25,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: rod
            ? [const Color(0xff36cfff), const Color(0xff0878bc)]
            : [const Color(0xffffdd45), const Color(0xffec9800)],
      ),
      border: Border.all(
        color: rod ? const Color(0xff075987) : const Color(0xffaf6300),
        width: 1.5,
      ),
      borderRadius: BorderRadius.circular(4),
      boxShadow: const [
        BoxShadow(
          color: Color(0x22000000),
          offset: Offset(1, 2),
          blurRadius: 2,
        ),
      ],
    ),
    child: rod
        ? Column(
            children: List.generate(
              10,
              (i) => Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Color(0xff075987), width: 0.5),
                    ),
                  ),
                ),
              ),
            ),
          )
        : null,
  );
}
