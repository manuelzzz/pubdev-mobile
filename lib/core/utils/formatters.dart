import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

String formatCompactNumber(int value) {
  if (value >= 1000000) {
    final millions = value / 1000000;
    final formatted = millions >= 10
        ? millions.toStringAsFixed(0)
        : millions.toStringAsFixed(1);
    return '${_trimTrailingZero(formatted)}M';
  }
  if (value >= 1000) {
    final thousands = value / 1000;
    final formatted = thousands >= 100
        ? thousands.toStringAsFixed(0)
        : thousands.toStringAsFixed(1);
    return '${_trimTrailingZero(formatted)}k';
  }
  return value.toString();
}

String _trimTrailingZero(String value) {
  if (value.endsWith('.0')) {
    return value.substring(0, value.length - 2);
  }
  return value;
}

String formatPublishedDate(DateTime? date) {
  if (date == null) return 'Data desconhecida';
  return DateFormat('dd/MM/yyyy').format(date.toLocal());
}

String formatRelativeDate(DateTime? date) {
  if (date == null) return '';
  final now = DateTime.now();
  final diff = now.difference(date.toLocal());

  if (diff.inMinutes < 1) return 'agora';
  if (diff.inHours < 1) return 'há ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'há ${diff.inHours}h';
  if (diff.inDays == 1) return 'ontem';
  if (diff.inDays < 30) return 'há ${diff.inDays} dias';
  if (diff.inDays < 365) {
    final months = diff.inDays ~/ 30;
    return months == 1 ? 'há 1 mês' : 'há $months meses';
  }
  return formatPublishedDate(date);
}

Future<void> copyToClipboard(
  BuildContext context,
  String text, {
  String? feedbackMessage,
}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(feedbackMessage ?? 'Copiado: $text'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
}
