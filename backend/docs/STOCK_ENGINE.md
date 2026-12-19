# Stock Engine API

The stock engine is the single source of truth for every product stock change.
All stock mutations go through an immutable movement ledger and a single database
transaction that updates the product balance and writes the movement together.

## Data model

`StockMovement` (`stock_movements`)

| Field | Type | Notes |
|---|---|---|
| `id` | `String` (uuid) | Primary key |
| `productId` | `String` | Product reference |
| `type` | `StockMovementType` | `STOCK_IN`, `STOCK_OUT`, `STOCK_ADJUSTMENT`, `OPENING_BALANCE` |
| `quantity` | `Int` | Magnitude of the change. Always `> 0` for IN/OUT; `>= 0` for adjustments |
| `stockBefore` | `Int` | Stock before the operation |
| `stockAfter` | `Int` | Stock after the operation |
| `reason` | `String?` | Human readable reason |
| `reference` | `String?` | Document/reference number (e.g. purchase order, stock opname) |
| `userId` | `String?` | User who performed the operation |
| `createdAt` | `DateTime` | Timestamp |

Indexes: `(productId, createdAt)`, `type`, `createdAt`.

## Authentication and permissions

All endpoints require a valid JWT (`Authorization: Bearer <token>`).

| Endpoint | Roles |
|---|---|
| `POST /api/v1/stock/in` | `OWNER`, `MANAJEMEN_BARANG` |
| `POST /api/v1/stock/out` | `OWNER`, `MANAJEMEN_BARANG` |
| `POST /api/v1/stock/adjustment` | `OWNER`, `MANAJEMEN_BARANG` |
| `POST /api/v1/stock/opening-balance/initialize` | `OWNER` |
| `GET /api/v1/stock/movements` | any authenticated user |
| `GET /api/v1/stock/products/:productId/movements` | any authenticated user |

## Endpoints

### Stock IN

`POST /api/v1/stock/in`

```json
{
  "productId": "0f1b2c3d-...",
  "quantity": 10,
  "reason": "Penerimaan barang",
  "reference": "DO-2026-001"
}
```

Response `201`:

```json
{
  "id": "9a8b7c6d-...",
  "productId": "0f1b2c3d-...",
  "type": "STOCK_IN",
  "quantity": 10,
  "stockBefore": 5,
  "stockAfter": 15,
  "reason": "Penerimaan barang",
  "reference": "DO-2026-001",
  "userId": "user-uuid",
  "createdAt": "2026-11-29T10:00:00.000Z",
  "product": {
    "id": "0f1b2c3d-...",
    "name": "Paracetamol 500 mg",
    "productCode": "PARA001",
    "stock": 15,
    "baseUnit": { "name": "Tablet", "symbol": "tab" }
  },
  "user": { "id": "user-uuid", "username": "owner", "fullName": "Owner" }
}
```

### Stock OUT

`POST /api/v1/stock/out`

```json
{
  "productId": "0f1b2c3d-...",
  "quantity": 3,
  "reason": "Pengeluaran barang",
  "reference": "SO-2026-001"
}
```

Response `201` is the same shape as Stock IN with `type: "STOCK_OUT"`.
Returns `400 Bad Request` when the resulting stock would be negative.

### Stock adjustment

`POST /api/v1/stock/adjustment`

Uses the physically counted stock. The service calculates the difference against
the current system stock and stores the resulting balance.

```json
{
  "productId": "0f1b2c3d-...",
  "actualStock": 7,
  "reason": "Stock opname harian",
  "reference": "OPN-2026-001"
}
```

Response `201`:

```json
{
  "difference": -3,
  "movement": {
    "id": "1a2b3c4d-...",
    "productId": "0f1b2c3d-...",
    "type": "STOCK_ADJUSTMENT",
    "quantity": 3,
    "stockBefore": 10,
    "stockAfter": 7,
    "reason": "Stock opname harian",
    "reference": "OPN-2026-001",
    "userId": "user-uuid",
    "createdAt": "2026-11-29T10:05:00.000Z",
    "product": { "...": "..." },
    "user": { "...": "..." }
  }
}
```

A zero-difference count is still recorded with `quantity: 0` and
`difference: 0` so the physical count is documented.

### Opening balance initialization

`POST /api/v1/stock/opening-balance/initialize`

Creates an `OPENING_BALANCE` movement for every product that currently has
positive stock but no movement history. It **does not change product stock** and
is idempotent: products that already have any movement are skipped.

Response `201`:

```json
{
  "initialized": 2,
  "skipped": 1,
  "movements": [
    {
      "id": "5e6f7a8b-...",
      "productId": "0f1b2c3d-...",
      "type": "OPENING_BALANCE",
      "quantity": 25,
      "stockBefore": 0,
      "stockAfter": 25,
      "reason": "Opening balance initialization",
      "userId": "user-uuid",
      "createdAt": "2026-11-29T10:10:00.000Z"
    }
  ]
}
```

New products created with an initial `stock` greater than zero automatically get
an `OPENING_BALANCE` movement inside the product creation transaction.

### Movement history

`GET /api/v1/stock/movements?page=1&limit=10&productId=<uuid>&type=STOCK_IN&search=DO-001`

All query parameters are optional. `search` matches reason, reference, product
name, and product code.

Response `200`:

```json
{
  "data": [
    {
      "id": "9a8b7c6d-...",
      "productId": "0f1b2c3d-...",
      "type": "STOCK_IN",
      "quantity": 10,
      "stockBefore": 5,
      "stockAfter": 15,
      "reason": "Penerimaan barang",
      "reference": "DO-2026-001",
      "userId": "user-uuid",
      "createdAt": "2026-11-29T10:00:00.000Z",
      "product": { "...": "..." },
      "user": { "...": "..." }
    }
  ],
  "total": 1,
  "page": 1,
  "limit": 10
}
```

### Product movement history

`GET /api/v1/stock/products/:productId/movements?page=1&limit=10&type=STOCK_OUT`

Same response shape as the global movement history, scoped to one product.
Returns `404 Not Found` when the product does not exist.

## Integrity guarantees

- Stock update and movement creation happen in one Prisma transaction.
- Stock is updated with a compare-and-set (`WHERE id = ? AND stock = stockBefore`),
  so concurrent updates cannot silently overwrite each other.
- Concurrent conflicts are retried up to 3 times, then return `409 Conflict`.
- Stock OUT is rejected when it would produce negative stock.
- Inactive products are rejected for all stock mutations.
- Stock cannot be changed through `PATCH /api/v1/products/:id`; the `stock`
  field was removed from `UpdateProductDto`. Use the stock endpoints instead.
