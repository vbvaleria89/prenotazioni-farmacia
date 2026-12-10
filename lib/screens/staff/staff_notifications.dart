import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../app.dart';
import '../../models/appointment.dart';
import '../../models/recall.dart';
import '../../models/settings.dart';
import '../../services/booking_service.dart';
import '../../theme/brand.dart';
import 'ricetta_info.dart';
import 'staff_recall.dart';

String _fmt(DateTime? t) => t == null ? '' : '${t.day}/${t.month}/${t.year} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Badge con notifiche non lette + rimborsi pending.
class UnreadBadge extends StatelessWidget {
  final Widget child;
  const UnreadBadge({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<List<StaffNotification>>(
      stream: bookingService.watchNotifications(),
      builder: (context, snapN) {
        return StreamBuilder<List<Appointment>>(
          stream: bookingService.watchPendingRefunds(),
          builder: (context, snapR) {
            return StreamBuilder<int>(
              stream: watchRecallDaAvvisareCount(),
              builder: (context, snapC) {
                final unread = (snapN.data ?? const []).where((x) => !x.readByUid(uid)).length;
                final refunds = (snapR.data ?? const []).length;
                final recall = snapC.data ?? 0;
                final n = unread + refunds + recall;
                return Badge(isLabelVisible: n > 0, label: Text(n > 99 ? '99+' : '$n'), child: child);
              },
            );
          },
        );
      },
    );
  }
}

Stream<int> watchRecallDaAvvisareCount() {
  return bookingService.settingsStream().asyncExpand((s) {
    return bookingService.watchRecallAppointments().asyncExpand((appuntamenti) {
      return bookingService.watchRecalls().map((recalls) {
        return recallDaNotificare(recallVoci(appuntamenti, recalls, s.recallLeadDays, DateTime.now())).length;
      });
    });
  });
}

class StaffNotificationsPage extends StatelessWidget {
  const StaffNotificationsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: const BrandAppBar(subtitle: 'Notifiche'),
      body: StreamBuilder<PharmacySettings>(
        stream: bookingService.settingsStream(),
        builder: (context, snapS) {
          final lead = snapS.data?.recallLeadDays ?? 15;
          return StreamBuilder<List<Appointment>>(
            stream: bookingService.watchRecallAppointments(),
            builder: (context, snapRecallA) {
              return StreamBuilder<List<RecallRecord>>(
                stream: bookingService.watchRecalls(),
                builder: (context, snapRecallR) {
                  final daAvvisare = recallDaNotificare(recallVoci(
                    snapRecallA.data ?? const [],
                    snapRecallR.data ?? const [],
                    lead,
                    DateTime.now(),
                  ));
                  return StreamBuilder<List<Appointment>>(
        stream: bookingService.watchPendingRefunds(),
        builder: (context, snapR) {
          final refunds = snapR.data ?? const <Appointment>[];
          return StreamBuilder<List<StaffNotification>>(
            stream: bookingService.watchNotifications(),
            builder: (context, snap) {
              if (snap.hasError) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Notifiche non disponibili: ${snap.error}')));
              if (!snap.hasData && !snapR.hasData) return const Center(child: CircularProgressIndicator());
              final list = snap.data ?? const <StaffNotification>[];
              if (list.isEmpty && refunds.isEmpty && daAvvisare.isEmpty) return const Center(child: Text('Nessuna notifica'));
              final unread = list.where((x) => !x.readByUid(uid)).toList();
              return ListView(padding: const EdgeInsets.all(16), children: [
                if (daAvvisare.isNotEmpty) ...[
                  const Text('Recall', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF8A6100))),
                  const SizedBox(height: 8),
                  for (final v in daAvvisare) Card(
                    color: const Color(0xFFFFF1CC).withValues(alpha: 0.7),
                    child: ListTile(
                      leading: const Icon(Icons.assignment_return, color: Color(0xFF8A6100)),
                      title: const Text('Notificare il recall al cliente', style: TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${v.appointment.customerName} · ${v.appointment.service.name}\nProssimo controllo ${_fmt(v.record?.prossimoControllo)}\nApri la scheda per il WhatsApp di remind'),
                      isThreeLine: true,
                      onTap: () => apriSchedaRecall(context, v.appointment.id),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (refunds.isNotEmpty) ...[
                  const Text('Da rimborsare', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF9B2C2C))),
                  const SizedBox(height: 8),
                  for (final a in refunds) Card(
                    color: const Color(0xFFFADBD8).withValues(alpha: 0.45),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Prenotazione ${a.shortCode} annullata — rimborsare / chiamare il cliente',
                            style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF9B2C2C))),
                        const SizedBox(height: 6),
                        Text('${a.customerName} · Tel. ${a.phone}${a.service.prezzoFinale != null ? ' · € ${a.service.prezzoFinale!.toStringAsFixed(2)}' : ''}${a.metodoPagamento != null ? ' · ${a.metodoPagamento}' : ''}'),
                        Text('${a.service.name} · appuntamento ${_fmt(a.start)} · annullata da ${a.annullatoDa == 'cliente' ? 'cliente' : 'staff'}'),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF9B2C2C)),
                            onPressed: () => segnaRimborsato(context, a),
                            icon: const Icon(Icons.currency_exchange),
                            label: const Text('Segna rimborsato'),
                          ),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (list.isNotEmpty) const Text('Prenotazioni e assegnazioni', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Brand.primary)),
                if (unread.isNotEmpty) Align(alignment: Alignment.centerRight, child: TextButton.icon(
                  onPressed: () async { for (final x in unread) { await bookingService.markNotificationRead(x.id); } },
                  icon: const Icon(Icons.done_all), label: const Text('Segna tutte come lette'))),
                for (final x in list)
                  if (!x.isRimborso) Card(
                    color: x.readByUid(uid) ? null : (x.isNoleggio ? const Color(0xFFB45309).withValues(alpha: 0.10) : Brand.green.withValues(alpha: 0.08)),
                    child: ListTile(
                      leading: Icon(
                        x.isNoleggio
                            ? Icons.precision_manufacturing_outlined
                            : (x.readByUid(uid) ? Icons.notifications_none : Icons.notifications_active),
                        color: x.isNoleggio
                            ? const Color(0xFFB45309)
                            : (x.readByUid(uid) ? Colors.black38 : Brand.green),
                      ),
                      title: Text(
                        x.isNoleggio
                            ? 'Da fittare: ${x.serviceName} · ${x.customerName}'
                            : (x.isAssegnazione ? 'Ti è stato assegnato: ${x.serviceName}' : '${x.serviceName} · ${x.customerName}'),
                        style: TextStyle(fontWeight: x.readByUid(uid) ? FontWeight.w500 : FontWeight.w800),
                      ),
                      subtitle: Text(
                        x.isNoleggio
                            ? 'Prenotare Holter per ${_fmt(x.start)}. Nella prenotazione usa «Holter prenotato» quando l\'hai fittato.${x.createdAt != null ? '\nRicevuta: ${_fmt(x.createdAt)}' : ''}'
                            : 'Appuntamento: ${_fmt(x.start)}${x.createdAt != null ? '\nRicevuta: ${_fmt(x.createdAt)}' : ''}',
                      ),
                      isThreeLine: true,
                      onTap: x.readByUid(uid) ? null : () => bookingService.markNotificationRead(x.id),
                    ),
                  ),
              ]);
            },
          );
        },
      );
                },
              );
            },
          );
        },
      ),
    );
  }
}
