import 'package:flutter/material.dart';
import 'package:univmarket_app/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:univmarket_app/data/models.dart';
import 'demo_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the Sell form swaps item fields for lease fields', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(520, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = await DemoRepository.open();
    await tester.pumpWidget(UnivMarketApp(repository: repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sell').last);
    await tester.pumpAndSettle();
    expect(find.text('Condition'), findsOneWidget);
    expect(find.text('Move in'), findsNothing);

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sublease').last);
    await tester.pumpAndSettle();
    expect(find.text('Condition'), findsNothing);
    expect(find.text('Move in'), findsOneWidget);
    expect(find.text('Rent per month in USD'), findsOneWidget);
    expect(find.text('Apartment or complex name'), findsOneWidget);
    expect(find.text('Pickup location'), findsNothing);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Spring room');
    await tester.enterText(fields.at(1), '650');
    await tester.enterText(fields.at(2), 'Room in a shared apartment.');
    await tester.enterText(
      find.byKey(const Key('sell-apartment')),
      'Example Apartments',
    );
    await tester.ensureVisible(find.text('Post listing'));
    await tester.tap(find.text('Post listing'));
    await tester.pumpAndSettle();
    // No dates chosen yet: nothing is posted and the reason is shown.
    expect(find.text('Choose the move-in and move-out dates.'), findsOneWidget);
    expect(repo.listListings().first.title, isNot('Spring room'));
  });

  Future<void> post(
    DemoRepository repo, {
    DateTime? start,
    DateTime? end,
    int? bedrooms,
    bool furnished = false,
  }) => repo.createListing(
    title: 'Spring semester room',
    price: 650,
    condition: Condition.good,
    category: 'Sublease',
    description: 'Room in a shared apartment, utilities included.',
    acceptsTrades: false,
    customPickup: 'Example Apartments',
    leaseStart: start,
    leaseEnd: end,
    bedrooms: bedrooms,
    furnished: furnished,
  );

  test('a sublease shows its dates, size and rent per month', () async {
    final repo = await DemoRepository.open();
    await post(
      repo,
      start: DateTime(2027, 1, 12),
      end: DateTime(2027, 5, 10),
      bedrooms: 2,
      furnished: true,
    );
    final listing = repo.listListings().first;
    expect(listing.isSublease, isTrue);
    expect(listing.zone, 'Example Apartments');
    expect(listing.leaseSummary, 'Jan 12 – May 10 · 2 bd · Furnished');
    // Survives a restart: the lease facts are saved with the listing.
    final again = (await DemoRepository.open()).listListings().first;
    expect(again.leaseSummary, listing.leaseSummary);
  });

  test('a studio reads as Studio and ordinary items have no lease line', () {
    final studio = Listing(
      id: 's',
      icon: 'home',
      title: 'Studio',
      price: 900,
      condition: Condition.good,
      zone: 'Somewhere',
      tag: 'Sublease',
      trades: false,
      description: 'A studio apartment.',
      sellerId: 'x',
      leaseStart: DateTime(2027, 6, 1),
      leaseEnd: DateTime(2027, 8, 15),
      bedrooms: 0,
    );
    expect(studio.leaseSummary, 'Jun 1 – Aug 15 · Studio');
    expect(Listing.fromJson(studio.toJson()).leaseSummary, studio.leaseSummary);
    final lamp = Listing(
      id: 'l',
      icon: 'lamp',
      title: 'Lamp',
      price: 10,
      condition: Condition.good,
      zone: 'Library',
      tag: 'Dorm',
      trades: false,
      description: 'A desk lamp.',
      sellerId: 'x',
    );
    expect(lamp.leaseSummary, isNull);
  });

  test('a sublease needs dates in order and a bedroom count', () async {
    final repo = await DemoRepository.open();
    final count = repo.listListings().length;
    await expectLater(post(repo, bedrooms: 1), throwsArgumentError);
    await expectLater(
      post(
        repo,
        start: DateTime(2027, 5, 10),
        end: DateTime(2027, 1, 12),
        bedrooms: 1,
      ),
      throwsArgumentError,
    );
    await expectLater(
      post(repo, start: DateTime(2027, 1, 12), end: DateTime(2027, 5, 10)),
      throwsArgumentError,
    );
    expect(repo.listListings().length, count);
  });
}
