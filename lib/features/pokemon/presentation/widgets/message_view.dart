import 'package:flutter/material.dart';

/// A centered message with optional **Retry** and **Back to Pokédex** buttons.
class MessageView extends StatelessWidget {
  const MessageView({
    required this.message,
    this.onRetry,
    this.onBack,
    super.key,
  });

  final String message;

  /// Without it there is no **Retry** button.
  final VoidCallback? onRetry;

  /// Without it there is no **Back to Pokédex** button.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    const backLabel = Text('Back to Pokédex');

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
            ],
            if (onBack != null) ...[
              SizedBox(height: onRetry == null ? 16 : 8),
              // The main action: retrying, if it is possible.
              if (onRetry == null)
                FilledButton(onPressed: onBack, child: backLabel)
              else
                TextButton(onPressed: onBack, child: backLabel),
            ],
          ],
        ),
      ),
    );
  }
}
