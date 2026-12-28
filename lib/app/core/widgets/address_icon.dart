import 'package:flutter/material.dart';

IconData addressIconFor(String label) {
  switch (label.trim().toLowerCase()) {
    case 'home':
      return Icons.home_rounded;
    case 'work':
      return Icons.work_rounded;
    default:
      return Icons.location_on_rounded;
  }
}

/// Consistent icon for saved address labels across sheets and checkout.
class AddressIcon extends StatelessWidget {
  const AddressIcon(this.label, {super.key, this.size, this.color});

  final String label;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Icon(addressIconFor(label), size: size, color: color);
  }
}
