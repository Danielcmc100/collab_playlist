import 'package:collab_playlist/core/utils/invite_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildInviteLink', () {
    test('gera URL canonica com codigo normalizado', () {
      expect(
        buildInviteLink(' abc123 '),
        'https://collab-setlists.web.app/join/ABC123',
      );
    });
  });
}
