import 'package:amar_pharmacy/core/constants/medicine_options.dart';
import 'package:amar_pharmacy/data/local/app_database.dart';
import 'package:amar_pharmacy/data/models/medicine_models.dart';
import 'package:amar_pharmacy/data/models/party_models.dart';
import 'package:amar_pharmacy/data/models/sale_models.dart';
import 'package:amar_pharmacy/data/repositories/medicine_repository.dart';
import 'package:amar_pharmacy/data/repositories/party_repository.dart';
import 'package:amar_pharmacy/data/repositories/sale_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late PartyRepository parties;
  late SaleRepository sales;
  late MedicineRepository medicines;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    parties = PartyRepository(db);
    sales = SaleRepository(db);
    medicines = MedicineRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> addMedicine() {
    return medicines.save(
      MedicineInput(
        name: 'Napa',
        unit: MedicineOptions.strip,
        piecesPerUnit: 10,
        batches: [
          BatchInput(
            batchNumber: 'B1',
            expiryDate: DateTime(2030),
            purchasePrice: 1000,
            salePrice: 1500,
            quantity: 100,
          ),
        ],
      ),
    );
  }

  Future<void> addSale({
    required int partyId,
    required int medicineId,
    required DateTime soldAt,
    required int quantity,
    required int unitPrice,
    int paid = 0,
  }) {
    return sales.save(
      SaleInput(
        soldAt: soldAt,
        partyId: partyId,
        paid: paid,
        items: [
          SaleItemInput(
            medicineId: medicineId,
            quantity: quantity,
            unitPrice: unitPrice,
          ),
        ],
      ),
    );
  }

  test('payments clear opening due then oldest invoices first', () async {
    final medicineId = await addMedicine();
    final customer = await parties.add(PartyType.customer, 'Rahim', null);
    await parties.addOpeningDue(customer.id, 500);
    await addSale(
      partyId: customer.id,
      medicineId: medicineId,
      soldAt: DateTime(2026, 1, 1),
      quantity: 1,
      unitPrice: 1000,
    );
    await addSale(
      partyId: customer.id,
      medicineId: medicineId,
      soldAt: DateTime(2026, 2, 1),
      quantity: 2,
      unitPrice: 1000,
    );

    var detail = await parties.detail(customer.id);
    expect(detail!.party.dueAmount, 3500);

    await parties.recordPayment(
      PartyPaymentInput(
        partyId: customer.id,
        amount: 800,
        paidAt: DateTime.now(),
      ),
    );

    detail = await parties.detail(customer.id);
    final oldest = detail!.sales.firstWhere(
      (item) => item.sale.soldAt == DateTime(2026, 1, 1),
    );
    final newest = detail.sales.firstWhere(
      (item) => item.sale.soldAt == DateTime(2026, 2, 1),
    );
    expect(detail.party.openingDue, 0);
    expect(oldest.sale.paidAmount, 300);
    expect(newest.sale.paidAmount, 0);
    expect(detail.party.dueAmount, 2700);

    await parties.recordPayment(
      PartyPaymentInput(
        partyId: customer.id,
        amount: 1000,
        paidAt: DateTime.now(),
      ),
    );

    detail = await parties.detail(customer.id);
    final oldestAfter = detail!.sales.firstWhere(
      (item) => item.sale.soldAt == DateTime(2026, 1, 1),
    );
    final newestAfter = detail.sales.firstWhere(
      (item) => item.sale.soldAt == DateTime(2026, 2, 1),
    );
    expect(oldestAfter.sale.paidAmount, 1000);
    expect(newestAfter.sale.paidAmount, 300);
    expect(detail.party.dueAmount, 1700);
    expect(
      detail.payments.every((record) => record.accountName == 'Cash'),
      isTrue,
    );
  });

  test(
    'payments without an account are reported without an account name',
    () async {
      final customer = await parties.add(PartyType.customer, 'Old', null);
      await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              partyId: customer.id,
              direction: PaymentDirection.received,
              amount: 100,
              paidAt: DateTime(2026, 1, 1),
            ),
          );
      final detail = await parties.detail(customer.id);
      expect(detail!.payments.single.accountName, isNull);
    },
  );

  test(
    'opening due corrections preserve history and leave sales alone',
    () async {
      final medicineId = await addMedicine();
      final customer = await parties.add(PartyType.customer, 'Rahim', null);
      await parties.addOpeningDue(customer.id, 500);
      await addSale(
        partyId: customer.id,
        medicineId: medicineId,
        soldAt: DateTime(2026, 1, 1),
        quantity: 1,
        unitPrice: 1000,
      );

      var detail = await parties.detail(customer.id);
      expect(detail!.party.dueAmount, 1500);
      expect(detail.openingAdjustments.length, 1);
      expect(detail.openingAdjustments.single.previousAmount, 0);
      expect(detail.openingAdjustments.single.newAmount, 500);
      expect(detail.openingAdjustments.single.delta, 500);

      await parties.correctOpeningDue(customer.id, 300);
      detail = await parties.detail(customer.id);
      expect(detail!.party.openingDue, 300);
      expect(detail.party.dueAmount, 1300);
      expect(detail.sales.single.sale.totalAmount, 1000);
      expect(detail.sales.single.sale.paidAmount, 0);
      expect(detail.openingAdjustments.length, 2);
      expect(detail.openingAdjustments.first.previousAmount, 500);
      expect(detail.openingAdjustments.first.newAmount, 300);
      expect(detail.openingAdjustments.first.delta, -200);

      await parties.correctOpeningDue(customer.id, 0);
      detail = await parties.detail(customer.id);
      expect(detail!.party.openingDue, 0);
      expect(detail.party.dueAmount, 1000);
      expect(detail.openingAdjustments.length, 3);

      await expectLater(
        parties.correctOpeningDue(customer.id, -1),
        throwsA(isA<InvalidPaymentException>()),
      );
    },
  );

  test('payments reject invalid and overpaid amounts', () async {
    final customer = await parties.add(PartyType.customer, 'Rahim', null);
    await parties.addOpeningDue(customer.id, 500);

    await expectLater(
      parties.recordPayment(
        PartyPaymentInput(
          partyId: customer.id,
          amount: 501,
          paidAt: DateTime(2026, 1, 1),
        ),
      ),
      throwsA(isA<OverpaymentException>()),
    );
    await expectLater(
      parties.recordPayment(
        PartyPaymentInput(
          partyId: customer.id,
          amount: 0,
          paidAt: DateTime(2026, 1, 1),
        ),
      ),
      throwsA(isA<InvalidPaymentException>()),
    );

    final detail = await parties.detail(customer.id);
    expect(detail!.party.dueAmount, 500);
    expect(detail.payments, isEmpty);
  });

  test('parties with transactions or payments cannot be deleted', () async {
    final medicineId = await addMedicine();
    final customer = await parties.add(PartyType.customer, 'Rahim', null);
    await addSale(
      partyId: customer.id,
      medicineId: medicineId,
      soldAt: DateTime(2026, 1, 1),
      quantity: 1,
      unitPrice: 1000,
    );

    await expectLater(
      parties.delete(customer.id),
      throwsA(isA<PartyInUseException>()),
    );

    final paid = await parties.add(PartyType.customer, 'Paid', null);
    await parties.addOpeningDue(paid.id, 100);
    await parties.recordPayment(
      PartyPaymentInput(partyId: paid.id, amount: 100, paidAt: DateTime.now()),
    );
    await expectLater(
      parties.delete(paid.id),
      throwsA(isA<PartyInUseException>()),
    );

    final empty = await parties.add(PartyType.customer, 'Empty', null);
    await parties.delete(empty.id);
    expect(await parties.detail(empty.id), isNull);
  });
}
