import 'package:flutter_test/flutter_test.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rwizi/features/create_pin/bloc/create_pin_cubit.dart';
import 'package:rwizi/features/create_pin/bloc/create_pin_state.dart';

class _FakePins implements PinRepository {
  _FakePins({this.fail = false});

  final bool fail;
  String? saved;

  @override
  Future<bool> hasPin() async => saved != null;

  @override
  Future<void> savePin(String pin) async {
    if (fail) throw Exception('keystore unavailable');
    saved = pin;
  }

  @override
  Future<bool> checkPin(String pin) async => pin == saved;

  // New on PinRepository for AuthBloc. Create PIN never calls them.
  @override
  Stream<bool> hasPinChanges() => Stream.value(saved != null);

  @override
  Future<void> deletePin() async => saved = null;
}

Future<void> _type(CreatePinCubit cubit, String pin) async {
  for (final char in pin.split('')) {
    await cubit.digitPressed(int.parse(char));
  }
}

void main() {
  test('a weak PIN is refused and cleared', () async {
    final cubit = CreatePinCubit(_FakePins());
    await _type(cubit, '111111');
    expect(
      cubit.state,
      const CreatePinState(error: PinError.weak),
    );
    await cubit.close();
  });

  test('a good PIN moves on to confirm', () async {
    final cubit = CreatePinCubit(_FakePins());
    await _type(cubit, '482915');
    expect(cubit.state.phase, PinPhase.confirm);
    expect(cubit.state.length, 0);
    await cubit.close();
  });

  test('a different second PIN starts over', () async {
    final cubit = CreatePinCubit(_FakePins());
    await _type(cubit, '482915');
    await _type(cubit, '482916');
    expect(cubit.state, const CreatePinState(error: PinError.mismatch));
    await cubit.close();
  });

  test('matching PINs are saved', () async {
    final pins = _FakePins();
    final cubit = CreatePinCubit(pins);
    await _type(cubit, '482915');
    await _type(cubit, '482915');
    expect(cubit.state.phase, PinPhase.saved);
    expect(pins.saved, '482915');
    await cubit.close();
  });

  test('a storage failure is reported, not thrown', () async {
    final cubit = CreatePinCubit(_FakePins(fail: true));
    await _type(cubit, '482915');
    await _type(cubit, '482915');
    expect(cubit.state, const CreatePinState(error: PinError.saveFailed));
    await cubit.close();
  });
}
