import 'dart:math';

import 'package:drift/drift.dart';

import '../../core/strings/app_strings.dart';
import '../local/app_database.dart';
import '../models/party_models.dart';
import 'ledger_repository.dart';

class PartyRepository {
  PartyRepository(this._db) : _ledger = LedgerRepository(_db);

  final AppDatabase _db;
  final LedgerRepository _ledger;

  Stream<List<Party>> watch(PartyType type) {
    return (_db.select(_db.parties)
          ..where((t) => t.type.equalsValue(type))
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch();
  }

  Stream<List<PartySummary>> watchSummaries({
    required PartyType type,
    String query = '',
    bool duesOnly = false,
  }) {
    final isCustomer = type == PartyType.customer;
    final total = isCustomer
        ? _db.sales.totalAmount.sum()
        : _db.purchases.totalAmount.sum();
    final paid = isCustomer
        ? _db.sales.paidAmount.sum()
        : _db.purchases.paidAmount.sum();
    final join = isCustomer
        ? leftOuterJoin(_db.sales, _db.sales.partyId.equalsExp(_db.parties.id))
        : leftOuterJoin(
            _db.purchases,
            _db.purchases.partyId.equalsExp(_db.parties.id),
          );

    var condition = _db.parties.type.equalsValue(type);
    final term = query.trim();
    if (term.isNotEmpty) {
      final pattern = '%$term%';
      condition =
          condition &
          (_db.parties.name.like(pattern) | _db.parties.phone.like(pattern));
    }
    if (duesOnly) {
      condition = condition & _db.parties.dueAmount.isBiggerThanValue(0);
    }

    final statement = _db.select(_db.parties).join([join])
      ..addColumns([total, paid])
      ..where(condition)
      ..groupBy([_db.parties.id])
      ..orderBy([OrderingTerm.asc(_db.parties.name)]);

    return statement.watch().map(
      (rows) => [
        for (final row in rows)
          PartySummary(
            party: row.readTable(_db.parties),
            totalPurchases: row.read(total) ?? 0,
            totalPaid: row.read(paid) ?? 0,
          ),
      ],
    );
  }

  Future<Set<String>> names(PartyType type) async {
    final rows =
        await (_db.selectOnly(_db.parties)
              ..addColumns([_db.parties.name])
              ..where(_db.parties.type.equalsValue(type)))
            .get();
    return {for (final row in rows) row.read(_db.parties.name)!.toLowerCase()};
  }

  Future<Party> add(
    PartyType type,
    String name,
    String? phone, {
    String? address,
    String? contactName,
    String? contactPhone,
  }) {
    return _db
        .into(_db.parties)
        .insertReturning(
          PartiesCompanion.insert(
            name: name,
            type: type,
            phone: Value(phone),
            address: Value(address),
            contactName: Value(contactName),
            contactPhone: Value(contactPhone),
          ),
        );
  }

  Future<void> update(
    int id, {
    required String name,
    String? phone,
    String? address,
    String? contactName,
    String? contactPhone,
  }) {
    return (_db.update(_db.parties)..where((t) => t.id.equals(id))).write(
      PartiesCompanion(
        name: Value(name),
        phone: Value(phone),
        address: Value(address),
        contactName: Value(contactName),
        contactPhone: Value(contactPhone),
      ),
    );
  }

  Future<PartyDetail?> detail(int id) async {
    final party = await (_db.select(
      _db.parties,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (party == null) return null;

    final saleRows = party.type == PartyType.customer
        ? await (_db.select(_db.sales)
                ..where((t) => t.partyId.equals(id))
                ..orderBy([
                  (t) => OrderingTerm.desc(t.soldAt),
                  (t) => OrderingTerm.desc(t.id),
                ]))
              .get()
        : <Sale>[];
    final purchaseRows = party.type == PartyType.supplier
        ? await (_db.select(_db.purchases)
                ..where((t) => t.partyId.equals(id))
                ..orderBy([
                  (t) => OrderingTerm.desc(t.purchasedAt),
                  (t) => OrderingTerm.desc(t.id),
                ]))
              .get()
        : <Purchase>[];
    final paymentRows =
        await (_db.select(_db.payments).join([
                leftOuterJoin(
                  _db.sales,
                  _db.sales.id.equalsExp(_db.payments.saleId),
                ),
                leftOuterJoin(
                  _db.purchases,
                  _db.purchases.id.equalsExp(_db.payments.purchaseId),
                ),
                leftOuterJoin(
                  _db.accounts,
                  _db.accounts.id.equalsExp(_db.payments.accountId),
                ),
              ])
              ..where(_db.payments.partyId.equals(id))
              ..orderBy([
                OrderingTerm.desc(_db.payments.paidAt),
                OrderingTerm.desc(_db.payments.id),
              ]))
            .get();
    final adjustmentRows =
        await (_db.select(_db.openingDueAdjustments)
              ..where((t) => t.partyId.equals(id))
              ..orderBy([
                (t) => OrderingTerm.desc(t.adjustedAt),
                (t) => OrderingTerm.desc(t.id),
              ]))
            .get();

    return PartyDetail(
      party: party,
      sales: [for (final sale in saleRows) PartySale(sale: sale)],
      purchases: [
        for (final purchase in purchaseRows) PartyPurchase(purchase: purchase),
      ],
      payments: [
        for (final row in paymentRows)
          PartyPaymentRecord(
            payment: row.readTable(_db.payments),
            reference: _paymentReference(row),
            accountName: row.readTableOrNull(_db.accounts)?.name,
          ),
      ],
      openingAdjustments: adjustmentRows,
    );
  }

  String? _paymentReference(TypedResult row) {
    final sale = row.readTableOrNull(_db.sales);
    if (sale != null) return sale.invoiceNumber;
    final purchase = row.readTableOrNull(_db.purchases);
    if (purchase != null) {
      return purchase.invoiceNumber ?? '#${purchase.id}';
    }
    return null;
  }

  Future<void> _recordOpeningAdjustment({
    required int partyId,
    required int previous,
    required int next,
    required int delta,
  }) {
    return _db
        .into(_db.openingDueAdjustments)
        .insert(
          OpeningDueAdjustmentsCompanion.insert(
            partyId: partyId,
            previousAmount: previous,
            newAmount: next,
            delta: delta,
            adjustedAt: DateTime.now(),
          ),
        );
  }

  Future<void> addOpeningDue(int partyId, int amount) {
    return _db.transaction(() async {
      if (amount <= 0) throw const InvalidPaymentException();
      final party = await (_db.select(
        _db.parties,
      )..where((t) => t.id.equals(partyId))).getSingleOrNull();
      if (party == null) throw const InvalidPaymentException();

      final previous = party.openingDue;
      final next = previous + amount;
      await (_db.update(_db.parties)..where((t) => t.id.equals(partyId))).write(
        PartiesCompanion(
          openingDue: Value(next),
          dueAmount: Value(party.dueAmount + amount),
        ),
      );
      await _recordOpeningAdjustment(
        partyId: partyId,
        previous: previous,
        next: next,
        delta: amount,
      );
    });
  }

  Future<void> correctOpeningDue(int partyId, int amount) {
    return _db.transaction(() async {
      if (amount < 0) throw const InvalidPaymentException();
      final party = await (_db.select(
        _db.parties,
      )..where((t) => t.id.equals(partyId))).getSingleOrNull();
      if (party == null) throw const InvalidPaymentException();

      final previous = party.openingDue;
      if (previous == amount) return;
      final delta = amount - previous;
      final newDue = party.dueAmount + delta;
      if (newDue < 0) throw const InvalidPaymentException();

      await (_db.update(_db.parties)..where((t) => t.id.equals(partyId))).write(
        PartiesCompanion(openingDue: Value(amount), dueAmount: Value(newDue)),
      );
      await _recordOpeningAdjustment(
        partyId: partyId,
        previous: previous,
        next: amount,
        delta: delta,
      );
    });
  }

  Future<void> recordPayment(PartyPaymentInput input) {
    return _db.transaction(() async {
      final party = await (_db.select(
        _db.parties,
      )..where((t) => t.id.equals(input.partyId))).getSingleOrNull();
      if (party == null) throw const InvalidPaymentException();
      if (input.amount <= 0) throw const InvalidPaymentException();
      if (input.amount > party.dueAmount) throw const OverpaymentException();

      final accountId = input.accountId ?? await _ledger.cashAccountId();
      final direction = party.type == PartyType.customer
          ? PaymentDirection.received
          : PaymentDirection.paid;

      final purchaseId = input.purchaseId;
      if (purchaseId != null) {
        if (party.type != PartyType.supplier) {
          throw const InvalidPaymentException();
        }
        final purchase = await (_db.select(
          _db.purchases,
        )..where((t) => t.id.equals(purchaseId))).getSingleOrNull();
        if (purchase == null || purchase.partyId != party.id) {
          throw const InvalidPaymentException();
        }
        final invoiceDue = purchase.totalAmount - purchase.paidAmount;
        if (input.amount > invoiceDue) throw const OverpaymentException();

        await (_db.update(
          _db.purchases,
        )..where((t) => t.id.equals(purchaseId))).write(
          PurchasesCompanion(
            paidAmount: Value(purchase.paidAmount + input.amount),
          ),
        );
        await (_db.update(
          _db.parties,
        )..where((t) => t.id.equals(party.id))).write(
          PartiesCompanion(dueAmount: Value(party.dueAmount - input.amount)),
        );
        await _db
            .into(_db.payments)
            .insert(
              PaymentsCompanion.insert(
                partyId: party.id,
                purchaseId: Value(purchase.id),
                accountId: Value(accountId),
                direction: direction,
                amount: input.amount,
                paidAt: input.paidAt,
                note: Value(input.note),
              ),
            );
        await _ledger.addEntry(
          accountId: accountId,
          amount: input.amount,
          direction: LedgerDirection.moneyOut,
          type: LedgerType.supplierPayment,
          occurredAt: input.paidAt,
          description: AppStrings.supplierPayment,
          reference: purchase.invoiceNumber ?? '#${purchase.id}',
        );
        return;
      }

      var remaining = input.amount;
      var opening = party.openingDue;
      if (opening > 0) {
        final take = min(remaining, opening);
        opening -= take;
        remaining -= take;
      }

      if (party.type == PartyType.customer) {
        final openSales =
            await (_db.select(_db.sales)
                  ..where((t) => t.partyId.equals(party.id))
                  ..orderBy([
                    (t) => OrderingTerm.asc(t.soldAt),
                    (t) => OrderingTerm.asc(t.id),
                  ]))
                .get();
        for (final sale in openSales) {
          if (remaining <= 0) break;
          final due = sale.totalAmount - sale.paidAmount;
          if (due <= 0) continue;
          final take = min(remaining, due);
          await (_db.update(_db.sales)..where((t) => t.id.equals(sale.id)))
              .write(SalesCompanion(paidAmount: Value(sale.paidAmount + take)));
          remaining -= take;
        }
      } else {
        final openPurchases =
            await (_db.select(_db.purchases)
                  ..where((t) => t.partyId.equals(party.id))
                  ..orderBy([
                    (t) => OrderingTerm.asc(t.purchasedAt),
                    (t) => OrderingTerm.asc(t.id),
                  ]))
                .get();
        for (final purchase in openPurchases) {
          if (remaining <= 0) break;
          final due = purchase.totalAmount - purchase.paidAmount;
          if (due <= 0) continue;
          final take = min(remaining, due);
          await (_db.update(
            _db.purchases,
          )..where((t) => t.id.equals(purchase.id))).write(
            PurchasesCompanion(paidAmount: Value(purchase.paidAmount + take)),
          );
          remaining -= take;
        }
      }

      if (remaining > 0) throw const OverpaymentException();

      await (_db.update(
        _db.parties,
      )..where((t) => t.id.equals(party.id))).write(
        PartiesCompanion(
          openingDue: Value(opening),
          dueAmount: Value(party.dueAmount - input.amount),
        ),
      );
      await _db
          .into(_db.payments)
          .insert(
            PaymentsCompanion.insert(
              partyId: party.id,
              accountId: Value(accountId),
              direction: direction,
              amount: input.amount,
              paidAt: input.paidAt,
              note: Value(input.note),
            ),
          );

      final isCustomer = party.type == PartyType.customer;
      await _ledger.addEntry(
        accountId: accountId,
        amount: input.amount,
        direction: isCustomer
            ? LedgerDirection.moneyIn
            : LedgerDirection.moneyOut,
        type: isCustomer
            ? LedgerType.customerPayment
            : LedgerType.supplierPayment,
        occurredAt: input.paidAt,
        description: isCustomer
            ? AppStrings.customerPayment
            : AppStrings.supplierPayment,
        reference: party.name,
      );
    });
  }

  Future<void> delete(int partyId) {
    return _db.transaction(() async {
      final saleCount = _db.sales.id.count();
      final saleRow =
          await (_db.selectOnly(_db.sales)
                ..addColumns([saleCount])
                ..where(_db.sales.partyId.equals(partyId)))
              .getSingle();
      if ((saleRow.read(saleCount) ?? 0) > 0) {
        throw const PartyInUseException();
      }

      final purchaseCount = _db.purchases.id.count();
      final purchaseRow =
          await (_db.selectOnly(_db.purchases)
                ..addColumns([purchaseCount])
                ..where(_db.purchases.partyId.equals(partyId)))
              .getSingle();
      if ((purchaseRow.read(purchaseCount) ?? 0) > 0) {
        throw const PartyInUseException();
      }

      final paymentCount = _db.payments.id.count();
      final paymentRow =
          await (_db.selectOnly(_db.payments)
                ..addColumns([paymentCount])
                ..where(_db.payments.partyId.equals(partyId)))
              .getSingle();
      if ((paymentRow.read(paymentCount) ?? 0) > 0) {
        throw const PartyInUseException();
      }

      final party = await (_db.select(
        _db.parties,
      )..where((t) => t.id.equals(partyId))).getSingleOrNull();
      if (party == null) return;
      if (party.dueAmount != 0 || party.openingDue != 0) {
        throw const PartyInUseException();
      }

      await (_db.delete(_db.parties)..where((t) => t.id.equals(partyId))).go();
    });
  }
}
