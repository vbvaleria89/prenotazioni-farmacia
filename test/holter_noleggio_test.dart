import 'package:flutter_test/flutter_test.dart';
import 'package:farmacia_prenotazioni/models/appointment.dart';
import 'package:farmacia_prenotazioni/models/service_type.dart';

void main() {
  const svc = ServiceType(
    id: 'holter',
    name: 'Holter cardiaco',
    description: 'desc',
    duration: Duration(minutes: 30),
    giorni: {1, 2, 3, 4, 5},
    prezzo: 50,
  );

  Appointment apt({String? holterNoleggio}) => Appointment(
        id: 'abc123',
        service: svc,
        start: DateTime(2026, 12, 10, 10),
        customerName: 'Mario Rossi',
        phone: '3331234567',
        holterNoleggio: holterNoleggio,
      );

  test('holterDaFittare / holterFittato getters', () {
    expect(apt().hasHolterNoleggio, isFalse);
    expect(apt(holterNoleggio: Appointment.holterDaFittareValue).holterDaFittare, isTrue);
    expect(apt(holterNoleggio: Appointment.holterDaFittareValue).holterFittato, isFalse);
    expect(apt(holterNoleggio: Appointment.holterFittatoValue).holterFittato, isTrue);
    expect(apt(holterNoleggio: Appointment.holterFittatoValue).hasHolterNoleggio, isTrue);
  });

  test('toMap include holterNoleggio solo se valorizzato', () {
    expect(apt().toMap().containsKey('holterNoleggio'), isFalse);
    expect(apt(holterNoleggio: Appointment.holterDaFittareValue).toMap()['holterNoleggio'], 'daFittare');
  });
}
