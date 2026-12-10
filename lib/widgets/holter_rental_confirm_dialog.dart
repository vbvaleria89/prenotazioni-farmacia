import 'package:flutter/material.dart';
import '../app.dart';
import '../models/service_type.dart';
import '../theme/brand.dart';

/// Per staff/admin: se serve il secondo Holter (da fittare), chiede conferma non bloccante.
/// Restituisce `false` solo se l'utente annulla; altrimenti `true` (anche se non serve il noleggio).
Future<bool> confirmHolterRentalIfNeeded(
  BuildContext context,
  ServiceType service,
  DateTime start, {
  String? excludeId,
}) async {
  final needs = await bookingService.willNeedDeviceRental(service, start, excludeId: excludeId);
  if (!needs || !context.mounted) return true;
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (c) => AlertDialog(
      title: const Text('Hai prenotato l\'holter?'),
      content: Text(
        'Il primo ${service.deviceLabel.isEmpty ? 'Holter' : service.deviceLabel} è già impegnato in questo orario. '
        'Confermando salvi comunque la prenotazione: ricordati di fittare il secondo apparecchio.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annulla')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Brand.primary),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Continua'),
        ),
      ],
    ),
  );
  return ok == true;
}
