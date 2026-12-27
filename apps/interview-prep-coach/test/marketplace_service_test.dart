import 'package:flutter_test/flutter_test.dart';
import 'package:interview_prep_coach/src/services/marketplace_service.dart';

void main() {
  group('MarketplaceService', () {
    test('stripPii removes the fields that name a person', () {
      final sent = MarketplaceService.stripPii({
        'candidate_name': 'Marisol Reyes', 'email': 'm@example.com', 'phone': '+1 415 555 0137', //
        'linkedin_url': 'https://linkedin.example/m', 'resume_text': 'ten years', 'interviewer_name': 'Henrik',
        'company': 'Northwind', 'location': 'Berlin, Germany', 'outcome': 'offer',
      });
      expect(sent.keys, ['outcome', 'company_hash', 'location_region']);
      expect(sent['location_region'], 'EU-Central');
      expect('$sent', isNot(contains('Northwind')));
    });

    test('Multiple services can coexist', () {
      final service1 = MarketplaceService(
        hubUrl: 'https://modelmarket.dev',
        walletKey: 'a1' * 32,
      );
      final service2 = MarketplaceService(
        hubUrl: 'https://modelmarket.dev',
        walletKey: 'b2' * 32,
      );
      expect(service1, isNot(service2));
      service1.dispose();
      service2.dispose();
    });
  });
}
