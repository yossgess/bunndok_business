import 'package:flutter/material.dart';

/// Custom scan button widget
class ScanButton extends StatelessWidget {
  final VoidCallback onPressed;

  const ScanButton({
    required this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Material(
        color: Theme.of(context).colorScheme.primary,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Container(
            width: 80,
            height: 80,
            padding: const EdgeInsets.all(20),
            child: const Icon(
              Icons.document_scanner,
              color: Colors.white,
              size: 40,
            ),
          ),
        ),
      ),
    );
  }
}
