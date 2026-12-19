# Sales / POS API

The Sales / POS module (`SalesModule`) handles pharmacy point-of-sale transactions and integrates atomically with the Stock Engine (`StockModule`) to deduct stock via `STOCK_OUT` movements.

## Transaction Workflow

1. Cashier (`PEGAWAI` or `OWNER`) submits cart items, payment method, and paid amount to `POST /api/v1/sales`.
2. Backend validates product existence, active status, stock availability, duplicate items, and invoice uniqueness.
3. Backend calculates `sellingPrice` snapshot, item `subtotal`, `totalAmount`, and `changeAmount` authoritatively on the server.
4. Inside a single Prisma `$transaction` (with concurrency retries via `StockService.runInTransactionWithRetry`), the backend:
   - Deducts stock for each item via `StockService.stockOutInTransaction` (`STOCK_OUT`, `reference: invoiceNumber`).
   - Creates `Sale` (`COMPLETED`) and `SaleItem` records.
5. Audit log (`CREATE_SALE`) is recorded after transaction commit.

## Authorization

All endpoints require a valid JWT (`Authorization: Bearer <token>`) and `RoleGuard`:
- `POST /api/v1/sales`: `OWNER`, `PEGAWAI`
- `GET /api/v1/sales`: `OWNER`, `PEGAWAI`, `MANAJEMEN_BARANG`
- `GET /api/v1/sales/:id`: `OWNER`, `PEGAWAI`, `MANAJEMEN_BARANG`

## Endpoints

### Create Sale

`POST /api/v1/sales`

Request body:

```json
{
  "invoiceNumber": "INV-2026-001",
  "paymentMethod": "CASH",
  "paidAmount": 20000,
  "customerName": "Budi",
  "notes": "Resep umum",
  "items": [
    {
      "productId": "0f1b2c3d-...",
      "quantity": 2
    }
  ]
}
```

- `invoiceNumber` is optional; if omitted, the backend generates `INV-YYYYMMDD-XXXXXX`.
- `paymentMethod`: `CASH`, `QRIS`, `TRANSFER`, `DEBIT`.

Response `201 Created`:

```json
{
  "id": "sale-uuid",
  "invoiceNumber": "INV-2026-001",
  "totalAmount": "14000.00",
  "paidAmount": "20000.00",
  "changeAmount": "6000.00",
  "paymentMethod": "CASH",
  "status": "COMPLETED",
  "customerName": "Budi",
  "notes": "Resep umum",
  "userId": "user-uuid",
  "user": { "id": "user-uuid", "username": "kasir1", "fullName": "Kasir 1" },
  "items": [
    {
      "id": "item-uuid",
      "saleId": "sale-uuid",
      "productId": "0f1b2c3d-...",
      "productName": "Paracetamol 500 mg",
      "productCode": "PARA-500",
      "quantity": 2,
      "sellingPrice": "7000.00",
      "subtotal": "14000.00"
    }
  ],
  "createdAt": "2026-11-30T12:00:00.000Z",
  "updatedAt": "2026-11-30T12:00:00.000Z"
}
```

### List Sales

`GET /api/v1/sales?page=1&limit=10&paymentMethod=CASH&status=COMPLETED&search=INV-2026&startDate=2026-12-01T00:00:00Z&endDate=2026-12-02T23:59:59Z&userId=user-uuid`

All query parameters are optional. `search` matches `invoiceNumber`, `customerName`, and `notes`.

### Sales Report Summary (`OWNER` only)

`GET /api/v1/sales/reports/summary?startDate=2026-12-01T00:00:00Z&endDate=2026-12-31T23:59:59Z&groupBy=day`

`groupBy` accepts `day` (default), `week`, or `month`. Returns `totalRevenue`, `transactionCount`, `averageTransaction`, `paymentMethodBreakdown`, `topProducts`, and `trend`.

### Sale Detail

`GET /api/v1/sales/:id`

Returns `200 OK` with the sale, cashier, and items, or `404 Not Found`.

## Validation & Payment Rules

- `items` must contain at least 1 item; duplicate `productId` entries in the same request are rejected (`400 Bad Request`).
- `quantity` must be an integer `>= 1`.
- For `CASH`: `paidAmount >= totalAmount`; `changeAmount = paidAmount - totalAmount`.
- For `QRIS`, `TRANSFER`, `DEBIT`: `paidAmount` must equal `totalAmount`; `changeAmount = 0`.
- Duplicate `invoiceNumber` is rejected (`409 Conflict`).

## Known Limitations

- Refund, void/cancellation after completion, receipt printing, and batch/expiry tracking are out of scope for Step 17.
