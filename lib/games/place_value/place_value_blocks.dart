import 'package:flutter/material.dart';

/// Drawn blocks stay sharp at the portrait canvas's display scale.
class PlaceValueBlock extends StatelessWidget {
  const PlaceValueBlock({
    super.key,
    required this.ten,
    this.height = 180,
    this.width = 42,
  });
  final bool ten;
  final double height, width;
  @override
  Widget build(BuildContext context) => Container(
    width: ten ? width : 65,
    height: ten ? height : 65,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(7),
      border: Border.all(
        color: ten ? const Color(0xffa46b00) : const Color(0xff00568e),
        width: 3,
      ),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: ten
            ? [
                const Color(0xffffef4c),
                const Color(0xffffb400),
                const Color(0xffdd8700),
              ]
            : [
                const Color(0xff44dbff),
                const Color(0xff008aff),
                const Color(0xff0064d4),
              ],
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x44322100),
          blurRadius: 4,
          offset: Offset(2, 5),
        ),
      ],
    ),
    child: ten
        ? Column(
            children: List.generate(
              10,
              (_) => Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Color(0xffb17900), width: 1.5),
                      top: BorderSide(color: Color(0x88fff9a1), width: 1),
                    ),
                  ),
                ),
              ),
            ),
          )
        : Align(
            alignment: Alignment.topCenter,
            child: Container(
              height: 5,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              color: const Color(0x99b6ffff),
            ),
          ),
  );
}
