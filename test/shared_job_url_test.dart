import 'package:flutter_test/flutter_test.dart';
import 'package:talentbridge/core/router/return_destination.dart';

void main() {
  test('shared job links use a crawlable path on the current web origin', () {
    final url = sharedJobUrl(
      Uri.parse('https://jobs.example:8443/#/jobs'),
      '0123456789abcdef01234567',
    );
    expect(url.toString(),
        'https://jobs.example:8443/shared/jobs/0123456789abcdef01234567');
    expect(url.fragment, isEmpty);
  });
}
