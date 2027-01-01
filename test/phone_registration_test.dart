import 'package:directbite/app/services/phone_registration.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the phone follows whoever is signed in, and nobody after', () async {
    String? user = 'ali';
    var number = 1;
    final log = <String>[];
    final phone = PhoneRegistration(
      userId: () => user,
      getToken: () async => 'token$number',
      deleteToken: () async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        log.add('delete token$number');
        number++;
      },
      sendToken: (token) async => log.add('$user $token'),
    );

    await phone.save();
    await phone.save(); // a renewed login: nothing new to tell the server
    expect(log, ['ali token1']);

    // Signs out, and someone else signs in before the token is gone.
    user = null;
    phone.forget();
    user = 'sara';
    await phone.save();
    expect(log, ['ali token1', 'delete token1', 'sara token2']);
  });

  test('a failed attempt is tried again', () async {
    var online = false;
    final sent = <String>[];
    final phone = PhoneRegistration(
      userId: () => 'ali',
      getToken: () async => 'token',
      deleteToken: () async {},
      sendToken: (token) async {
        if (!online) throw Exception('offline');
        sent.add(token);
      },
    );
    await phone.save();
    online = true;
    await phone.save();
    expect(sent, ['token']);
  });
}
