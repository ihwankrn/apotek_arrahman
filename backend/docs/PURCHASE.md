# Purchase Management API

The Purchase Management module (`PurchasesModule`) manages pharmacy procurement from suppliers and integrates atomically with the Stock Engine (`StockModule`) upon receipt.

## Purchase Workflow & Status Lifecycle

```
  POST /purchases
        │
        ▼
    [ DRAFT ] ──────── POST /purchases/:id/cancel ────────▶ [ CANCELLED ]
        │
        │ POST /purchases/:id/receive (atomic Prisma tx + Stock IN)
        ▼
   [ RECEIVED ]
```

- **DRAFT**: Initial status when a purchase order is created. Does **not** modify `Product.stock`.
- **RECEIVED**: Finalized status after goods are received. Increases `Product.stock` exactly once via `StockService.stockInInTransaction`. Cannot be received again or cancelled.
- **CANCELLED**: Cancelled draft purchase. Does **not** modify `Product.stock`. Cannot be received.

## Authorization

All endpoints require a valid JWT (`Authorization: Bearer <token>`) and are restricted via `JwtAuthGuard` + `RoleGuard` to:
- `OWNER`
- `MANAJEMEN_BARANG`

`PEGAWAI` (cashier) accounts receive `403 Forbidden`.

## Endpoints

### Create Purchase (`DRAFT`)

`POST /api/v1/purchases`

Request body:

```json
{
  "purchaseNumber": "PO-2026-001",
  "supplierId": 1,
  "notes": "Restock obat bebas",
  "items": [
    {
      "productId": "0f1b2c3d-...",
      "quantity": 10,
      "purchasePrice": 5000
    }
  ]
}
```

- `purchaseNumber` is optional; if omitted, the backend generates `PO-YYYYMMDD-XXXXXX`.
- `subtotal` and `totalAmount` are calculated exclusively on the backend.

Response `201 Created`:

```json
{
  "id": "purchase-uuid",
  "purchaseNumber": "PO-2026-001",
  "supplierId": 1,
  "status": "DRAFT",
  "totalAmount": "50000.00",
  "notes": "Restock obat bebas",
  "createdById": "user-uuid",
  "receivedById": null,
  "receivedAt": null,
  "supplier": { "id": 1, "name": "PT Farmasi Sejahtera", "isActive": true },
  "createdBy": { "id": "user-uuid", "username": "owner", "fullName": "Owner" },
  "receivedBy": null,
  "items": [
    {
      "id": "item-uuid",
      "purchaseId": "purchase-uuid",
      "productId": "0f1b2c3d-...",
      "productName": "Paracetamol 500 mg",
      "productCode": "PARA-500",
      "quantity": 10,
      "purchasePrice": "5000.00",
      "subtotal": "50000.00"
    }
  ],
  "createdAt": "2026-11-30T10:00:00.000Z",
  "updatedAt": "2026-11-30T10:00:00.000Z"
}
```

### List Purchases

`GET /api/v1/purchases?page=1&limit=10&status=DRAFT&supplierId=1&search=PO-2026`

All query parameters are optional. `search` matches `purchaseNumber`, `notes`, and `supplier.name`.

Response `200 OK`:

```json
{
  "data": [ ... ],
  "total": 1,
  "page": 1,
  "limit": 10
}
```

### Purchase Detail

`GET /api/v1/purchases/:id`

Returns `200 OK` with the purchase, supplier, creator, receiver, and items, or `404 Not Found`.

### Receive Purchase

`POST /api/v1/purchases/:id/receive`

Atomically marks the `DRAFT` purchase as `RECEIVED` (recording `receivedById` and `receivedAt`) and records one `STOCK_IN` movement per item via `StockService.stockInInTransaction`.

Response `200 OK`:

```json
{
  "purchase": { "id": "purchase-uuid", "status": "RECEIVED", "...": "..." },
  "movements": [
    {
      "id": "movement-uuid",
      "type": "STOCK_IN",
      "quantity": 10,
      "stockBefore": 5,
      "stockAfter": 15,
      "reason": "Purchase receipt (PO-2026-001)",
      "reference": "PO-2026-001"
    }
  ]
}
```

### Cancel Draft Purchase

`POST /api/v1/purchases/:id/cancel`

Marks a `DRAFT` purchase as `CANCELLED` without modifying stock. Returns `200 OK` with the updated purchase.

## Validation Rules

- `items` must contain at least 1 item.
- Duplicate `productId` entries within the same purchase are rejected (`400 Bad Request`).
- `quantity` must be an integer `>= 1`.
- `purchasePrice` must be `>= 0` (up to 2 decimal places) and is stored as a snapshot (`PurchaseItem.purchasePrice`, `productName`, `productCode`).
- `supplierId` must reference an existing active supplier.
- Each `productId` must reference an existing active product.
- `purchaseNumber` must be unique (`409 Conflict` if duplicated).

## Stock Engine Integration

- `PurchasesService.receive` runs inside `StockService.runInTransactionWithRetry`, wrapping a single Prisma `$transaction` with up to 3 concurrency retries.
- Uses compare-and-set on `Purchase` (`WHERE id = ? AND status = 'DRAFT'`) and on each `Product` (`WHERE id = ? AND stock = stockBefore`) inside `StockService.stockInInTransaction`.
- If any item fails (e.g. inactive product or concurrency conflict), the entire transaction rolls back — neither `Purchase.status` nor any `Product.stock` / `StockMovement` is persisted.

## Known Limitations

- Editing items of an existing `DRAFT` purchase is not included in this phase (cancel and recreate if changes are needed).
- Partial receiving, batch/lot numbers, and expiry date tracking are out of scope for Step 15.
