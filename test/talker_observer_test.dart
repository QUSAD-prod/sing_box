import 'package:flutter_test/flutter_test.dart';
import 'package:sing_box/sing_box.dart';

/// A minimal Talker stand-in that records what it received.
class _FakeTalker {
  final messages = <String>[];

  void info(dynamic message) => messages.add('info: $message');
  void warning(dynamic message) => messages.add('warning: $message');
  void error(dynamic message, [Object? error, StackTrace? stackTrace]) =>
      messages.add('error: $message');
  void debug(dynamic message) => messages.add('debug: $message');
}

void main() {
  test('onConnect never logs the configuration content', () {
    final talker = _FakeTalker();
    final observer = SingBoxTalkerObserver(talker);
    const secret =
        'vless://b831381d-6324-4d53-ad4f-8cda48b30811'
        '@vpn.example.com:443?security=reality&password=hunter2#Server';
    observer.onConnect(secret);
    final joined = talker.messages.join('\n');
    expect(joined, contains('configLength'));
    expect(joined, contains('${secret.length}'));
    expect(joined, isNot(contains('hunter2')));
    expect(joined, isNot(contains('b831381d')));
    expect(joined, isNot(contains('vpn.example.com')));
  });

  test('a Talker without the expected methods does not throw', () {
    final observer = SingBoxTalkerObserver(_MinimalTalker());
    observer.info('hello');
    observer.warning('careful');
    observer.error('broken', StateError('x'));
    observer.debug('trace');
  });
}

class _MinimalTalker {
  void debug(dynamic message) {}
}
