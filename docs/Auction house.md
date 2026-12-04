# Auction House

Source: `code/global/auctionhouse.dm`

Players list items for sale, other players bid on them, and the auction house hands
out the money and items when an auction ends. Players who are offline get their money
and items the next time they log in.

One global object, `auctioneer` (type `/auctioneer`), owns every auction. Each auction
is an `/auction_item`.

```
                    ┌──────────────────────┐
                    │      AUCTIONEER      │
                    │   (global, /ticker)  │
                    └──────────┬───────────┘
                               │
        ┌──────────────┬───────┴───────┬──────────────────┐
        │              │               │                  │
        ▼              ▼               ▼                  ▼
  ┌───────────┐  ┌───────────┐  ┌─────────────┐   ┌───────────────┐
  │ Auctions  │  │ Escrow &  │  │ Delivery    │   │ Database      │
  │           │  │ payouts   │  │             │   │ (sqlite)      │
  ├───────────┤  ├───────────┤  ├─────────────┤   ├───────────────┤
  │ create    │  │ bids held │  │ items to    │   │ change queues │
  │ bid       │  │ refunds   │  │ winner or   │   │ chunked       │
  │ cancel    │  │ proceeds  │  │ seller      │   │ writes        │
  │ expire    │  │ offline   │  │ offline     │   │ load on boot  │
  │           │  │ payouts   │  │ unclaimed   │   │               │
  └───────────┘  └───────────┘  └─────────────┘   └───────────────┘
```

> **Database status:** every line that touches the database directly (opening it,
> `Execute()`, reading rows, `Close()`) is commented out and starts with `// DB:`.
> Until those lines are uncommented, `db` is null, every `db_*` proc does nothing, and
> all auction state lives only in memory. **It is lost when the server shuts down**,
> including cash and items owed to offline players.

---

## Hooks into the rest of the game

| Where | Call | Purpose |
|---|---|---|
| `code/core/_world init.dm` → `world/New()` | `auctioneer.load()` | open the database, create tables, load active auctions |
| `code/core/_world init.dm` → `world/New()` | `Tickers += auctioneer` | `world.Tick()` then calls `auctioneer.Tick()` → `update()` |
| `code/core/_world init.dm` → `world/Del()` | `auctioneer.save_and_close()` | write everything still queued, close the database |
| `code/core/player connection.dm` → `mob/player/Login()` | `auctioneer.on_login(src)` | pay out cash and items stored while the player was offline |

---

## Auction lifecycle

An auction is in one of three states:

| Define | Value | Meaning |
|---|---|---|
| `AUCTION_ACTIVE` | 1 | listed, accepting bids |
| `AUCTION_SOLD` | 2 | ended with a winning bid |
| `AUCTION_CANCELLED` | 3 | cancelled by the seller or an admin, or expired with no bids |

```
                     create_auction()
                            │
                            ▼
                 ┌────────────────────┐
                 │   AUCTION_ACTIVE   │◄──────┐
                 └─────────┬──────────┘       │
                           │                  │ place_bid()
                           │                  │ (below buyout)
                           ├──────────────────┘
                           │
        ┌──────────────────┼───────────────────────┐
        │                  │                       │
  bid reaches        time runs out           cancel_auction()
  buyout price             │                       │
        │          ┌───────┴────────┐              │
        │          │                │              │
        │       has bid          no bid            │
        │          │                │              │
        ▼          ▼                ▼              ▼
  ┌────────────────────┐     ┌──────────────────────────┐
  │    AUCTION_SOLD    │     │    AUCTION_CANCELLED     │
  │                    │     │                          │
  │ money → seller     │     │ bid (if any) → bidder    │
  │ item  → winner     │     │ item → seller            │
  └────────────────────┘     └──────────────────────────┘
```

Closed auctions are removed from `auctions`. If the item's recipient is offline, the
auction moves to `unclaimed` until they log in.

---

## Creating an auction

`create_auction(mob/player/seller, item/I, start_price, buyout_price = 0, duration)`

```
            ┌───────────────────────────┐
            │      create_auction()     │
            └─────────────┬─────────────┘
                          ▼
            ┌───────────────────────────┐
            │ Item in seller.inventory? │──NO──► "You don't have that item."
            └─────────────┬─────────────┘
                       YES▼
            ┌───────────────────────────┐
            │ Item equipped?            │──YES─► "Unequip ... before selling it."
            └─────────────┬─────────────┘
                        NO▼
            ┌───────────────────────────┐
            │ buyout < start price?     │──YES─► "The buyout price can't be lower..."
            └─────────────┬─────────────┘
                        NO▼
            ┌───────────────────────────┐
            │ Clamp duration            │  default 24h, min 1 min, max 72h
            │ Remove item from seller   │
            │ Serialize item            │  savefile text export
            │ Assign id (next_id++)     │
            └─────────────┬─────────────┘
                          ▼
            ┌───────────────────────────┐
            │ auctions["id"] = A        │
            │ new_items += A            │──► written to DB on next update()
            └───────────────────────────┘
```

The auction house holds the item itself (`auction_item.item`) while it's listed.

---

## Bidding

`place_bid(mob/player/bidder, id, amount)`

A bid takes the money from the bidder straight away and holds it in escrow. The
previous highest bidder gets their bid back, **whether they're online or not**.

```
            ┌───────────────────────────┐
            │        place_bid()        │
            └─────────────┬─────────────┘
                          ▼
            ┌───────────────────────────┐
            │ Auction active and not    │──NO──► "That auction is no longer available."
            │ expired?                  │
            └─────────────┬─────────────┘
                       YES▼
            ┌───────────────────────────┐
            │ Bidder is the seller?     │──YES─► "You can't bid on your own auction."
            └─────────────┬─────────────┘
                        NO▼
            ┌───────────────────────────┐
            │ Already highest bidder?   │──YES─► "You are already the highest bidder."
            └─────────────┬─────────────┘
                        NO▼
            ┌───────────────────────────┐
            │ Cap amount at buyout      │
            └─────────────┬─────────────┘
                          ▼
            ┌───────────────────────────┐
            │ amount >= min_next_bid?   │──NO──► "The minimum bid is X."
            └─────────────┬─────────────┘
                       YES▼
            ┌───────────────────────────┐
            │ bidder.money >= amount?   │──NO──► "You can't afford that bid."
            └─────────────┬─────────────┘
                       YES▼
            ┌───────────────────────────┐
            │ bidder.money -= amount    │  escrow
            └─────────────┬─────────────┘
                          ▼
            ┌───────────────────────────┐
            │ Previous bid exists?      │──YES─► give_cash(previous bidder, old bid)
            └─────────────┬─────────────┘        "You were outbid on ..."
                          ▼
            ┌───────────────────────────┐
            │ Record new highest bid    │
            └─────────────┬─────────────┘
                          ▼
            ┌───────────────────────────┐
            │ amount >= buyout?         │──YES─► sell(A)
            └─────────────┬─────────────┘
                        NO▼
                 updated_items |= A
```

**Minimum bid** (`auction_item.min_next_bid()`):
- no bids yet → `start_price`
- otherwise → `bid + max(1, round(bid * min_bid_increment))` (5% by default)

---

## Cancelling

`cancel_auction(mob/player/by, id)`

| Who | No bids | Has bids |
|---|---|---|
| Seller | allowed | refused: "You can't cancel an auction that has bids." |
| Admin (`by.admin`) | allowed | allowed, the bid is refunded |
| Anyone else | refused | refused |

A cancelled auction refunds any standing bid and returns the item to the seller.

---

## Closing: sell and cancel

```
        ┌──────────────────────┐          ┌──────────────────────┐
        │       sell(A)        │          │      cancel(A)       │
        └──────────┬───────────┘          └──────────┬───────────┘
                   │                                 ▼
                   │                      ┌──────────────────────┐
                   │                      │ Has bid?             │──YES─► give_cash(bidder, bid)
                   │                      └──────────┬───────────┘
                   ▼                                 ▼
        ┌──────────────────────┐          ┌──────────────────────┐
        │ close(SOLD,          │          │ close(CANCELLED,     │
        │   recipient=winner)  │          │   recipient=seller)  │
        │ sold_items += A      │          │ cancelled_items += A │
        └──────────┬───────────┘          └──────────┬───────────┘
                   ▼                                 │
        give_cash(seller, bid)                       │
                   │                                 │
                   ▼                                 ▼
        ┌─────────────────────────────────────────────────────┐
        │                  deliver_item(A)                    │
        └─────────────────────────────────────────────────────┘
```

`close()` sets the state, `closed_at` and `recipient_ckey`, and removes the auction
from `auctions`.

`close_expired()` runs at the start of every `update()`. It first collects the
expired auctions, then closes them, so `auctions` isn't changed while it's being
looped over:
- has a bid → `sell()`
- no bid → `cancel()` (item back to the seller)

Expiry uses `world.realtime`, so time keeps counting across server restarts.

---

## Payouts and delivery

Every movement of cash goes through `give_cash()`, and every item hand-out goes
through `deliver_item()`. Both handle offline players.

```
          give_cash(ckey, amount, message)          deliver_item(A)
                       │                                  │
                       ▼                                  ▼
             ┌───────────────────┐              ┌───────────────────┐
             │ find_player(ckey) │              │ recipient online? │
             │ online?           │              └────┬─────────┬────┘
             └────┬─────────┬────┘                YES│         │NO
               YES│         │NO                      ▼         ▼
                  ▼         ▼               ┌──────────────┐ ┌──────────────────┐
        ┌──────────────┐ ┌───────────────┐  │ give_item()  │ │ unclaimed[ckey]  │
        │ money += amt │ │ pending_      │  │ item → inv.  │ │   |= A           │
        │ dirty_stat   │ │ payouts[ckey] │  │ claimed=TRUE │ └──────────────────┘
        │ chat message │ │   += amount   │  └──────────────┘
        └──────────────┘ └───────┬───────┘
                                 │ update() → flush_payouts()
                                 ▼   (only when the database is on)
                         ┌───────────────┐
                         │ payouts table │
                         └───────────────┘
```

### On login

`on_login(mob/player/p)` is called from `mob/player/Login()`.

```
                     ┌──────────────────────┐
                     │   player logs in     │
                     └──────────┬───────────┘
                                ▼
          ┌───────────────────────────────────────────┐
          │ amount  = pending_payouts[ckey]  (memory) │
          │ amount += db_claim_payouts(ckey) (DB)     │
          │ remove both                               │
          └─────────────────────┬─────────────────────┘
                                ▼
                     ┌──────────────────────┐
                     │ amount > 0?          │──YES─► money += amount
                     └──────────┬───────────┘        "The auction house paid you X..."
                                ▼
          ┌───────────────────────────────────────────┐
          │ db_load_unclaimed(ckey)                   │
          │ merge DB rows into unclaimed[ckey]        │
          │ (skips ids already in memory)             │
          └─────────────────────┬─────────────────────┘
                                ▼
          ┌───────────────────────────────────────────┐
          │ give_item() for each unclaimed auction    │
          │ "You received ..." / "... was returned"   │
          └───────────────────────────────────────────┘
```

**Why cash is never paid twice:** a payout lives in exactly one place at a time.
`flush_payouts()` writes the whole memory queue to the database in one go, with no
`sleep()`, and then empties it. `on_login()` reads and clears both memory and the
database. A login can't happen half-way through a flush.

### Item serialization

Items are stored as text so they can be rebuilt after a restart:

- `serialize_item(I)`: saves the item into a temporary savefile and returns `ExportText("/")`.
- `deserialize_item(A)`: imports that text and reads the item back. If that fails, it
  creates a fresh item from `item_type`.

While the server is running, the original object (`auction_item.item`) is used, and
deserializing is only needed for auctions loaded from the database.

---

## Update loop and database writes

`world.Tick()` → `auctioneer.Tick()` → `update()`

```
                  ┌────────────────────────────┐
                  │          update()          │
                  │      (set waitfor = 0)     │
                  └─────────────┬──────────────┘
                                ▼
                  ┌────────────────────────────┐
                  │ Already running, or less   │──YES─► return
                  │ than update_interval since │
                  │ last run?                  │
                  └─────────────┬──────────────┘
                              NO▼
                  ┌────────────────────────────┐
                  │ close_expired()            │
                  └─────────────┬──────────────┘
                                ▼
                  ┌────────────────────────────┐
                  │ flush_payouts()            │  all at once, no sleep
                  └─────────────┬──────────────┘
                                ▼
                  ┌────────────────────────────┐
                  │ Take the queues and swap   │  new changes go into fresh
                  │ in empty ones              │  queues for the next run
                  └─────────────┬──────────────┘
                                ▼
                  ┌────────────────────────────┐
                  │ Remove duplicates:         │
                  │ closed rows win over       │
                  │ inserts and updates        │
                  └─────────────┬──────────────┘
                                ▼
                  ┌────────────────────────────┐
                  │ write_chunked(new+closed,  │  full row,
                  │               "upsert")    │  INSERT OR REPLACE
                  │ write_chunked(updated,     │  changed fields only,
                  │               "update")    │  UPDATE
                  └─────────────┬──────────────┘
                                ▼
                  ┌────────────────────────────┐
                  │ Each chunk (chunk_size     │
                  │ rows) is one transaction,  │
                  │ sleep between chunks       │
                  └────────────────────────────┘
```

Details:
- `set waitfor = 0` stops the sleeps between chunks from stalling `world.Tick()`.
- The `updating` flag stops a second `update()` from starting while one is still writing.
- The body is wrapped in `try`/`catch`, so a runtime error is logged with
  `debug.exception()` instead of leaving `updating` stuck on.
- With no database, the queues are still emptied every run so they don't grow forever.
  Payouts are the exception: they stay in memory until the player logs in.

### Change queues

| Queue | Filled by | Written as |
|---|---|---|
| `new_items` | `create_auction()` | full row |
| `updated_items` | `place_bid()`, `give_item()` (claimed) | `UPDATE` of changing fields |
| `sold_items` | `sell()` | full row |
| `cancelled_items` | `cancel()` | full row |
| `pending_payouts` | `give_cash()` for offline players | `INSERT` into `payouts` |

### Shutdown

`save_and_close()` (from `world/Del()`) closes expired auctions, flushes payouts and
writes every queue in **one** transaction without sleeping, then closes the database.

---

## Database

File: `saves/auctionhouse.db` (`AUCTION_DB_PATH`). Every query goes through
`db_execute()`, which reports errors through `debug.error()`. All values are passed as
`?` parameters, never pasted into the SQL text.

### `auctions`

| Column | Type | Notes |
|---|---|---|
| `id` | INTEGER PRIMARY KEY | assigned by the auctioneer; `next_id` continues from `MAX(id)` on load |
| `state` | INTEGER | `AUCTION_ACTIVE` / `SOLD` / `CANCELLED` |
| `item_type` | TEXT | type path |
| `item_name` | TEXT | |
| `item_data` | TEXT | savefile text export of the item |
| `seller_ckey`, `seller_name` | TEXT | |
| `start_price`, `buyout_price` | INTEGER | buyout 0 = none |
| `bid` | INTEGER | current highest bid, 0 = none |
| `bidder_ckey`, `bidder_name` | TEXT | |
| `created_at`, `expires_at`, `closed_at` | REAL | `world.realtime` |
| `recipient_ckey` | TEXT | winner when sold, seller when cancelled |
| `claimed` | INTEGER | 1 once the recipient has the item |

Indexes: `auctions_state (state)`, `auctions_recipient (recipient_ckey, claimed)`.

### `payouts`

| Column | Type | Notes |
|---|---|---|
| `id` | INTEGER PRIMARY KEY AUTOINCREMENT | |
| `ckey` | TEXT | who is owed the money |
| `amount` | INTEGER | |
| `created_at` | REAL | `world.realtime` |

Index: `payouts_ckey (ckey)`. One row per payout. `db_claim_payouts()` sums them and
deletes them in one transaction.

### Turning the database on

1. Uncomment every line that starts with `// DB:` in `auctionhouse.dm`.
2. Nothing else needs to change: the `db_*` procs and `flush_payouts()` already check
   `db` and start working once it's set.

---

## Configuration

`/config/auctioneer`, stored on `auctioneer.config`:

| Var | Default | Meaning |
|---|---|---|
| `update_interval` | `20` | deciseconds between `update()` runs (2 s) |
| `chunk_size` | `10` | rows per database transaction |
| `default_duration` | `864000` | auction length when none is given (24 h) |
| `max_duration` | `2592000` | longest allowed auction (72 h) |
| `min_bid_increment` | `0.05` | each bid must beat the last by 5% (at least 1) |

`/config/auctioneer` overrides `New()` with an empty one, because `/config/New()`
would otherwise create every other sub-config inside it.

---

## Proc reference

### `/auctioneer`

| Proc | Description |
|---|---|
| `create_auction(seller, item, start_price, buyout_price, duration)` | List an item. Returns the `/auction_item`, or null on failure. |
| `get_auction(id)` | Active auction by id. |
| `place_bid(bidder, id, amount)` | Bid; refunds the previous bidder. Returns TRUE on success. |
| `cancel_auction(by, id)` | Cancel as seller (no bids) or admin. Returns TRUE on success. |
| `sell(A)` / `cancel(A)` | Close an auction and hand out money and the item. |
| `close(A, state, recipient)` | Shared bookkeeping for `sell()` and `cancel()`. |
| `close_expired()` | Close every auction whose time ran out. |
| `find_player(ckey)` | Online `/mob/player` with that ckey, or null. |
| `give_cash(ckey, amount, message)` | Pay now if online, otherwise store as a pending payout. |
| `deliver_item(A)` | Give the item now if the recipient is online, otherwise store it in `unclaimed`. |
| `give_item(p, A)` | Put the item in the player's inventory and mark it claimed. |
| `on_login(p)` | Pay out stored cash and items. |
| `serialize_item(I)` / `deserialize_item(A)` | Item ⇄ savefile text. |
| `update()` | Close expired auctions and write queued changes in chunks. |
| `write_chunked(rows, mode)` | Write rows, `chunk_size` per transaction. |
| `flush_payouts()` | Move pending payouts from memory to the database. |
| `save_and_close()` | Write everything at shutdown. |
| `load()` | Open the database, create tables, load active auctions. |
| `db_execute(q)` | Run a query, report errors. |
| `db_begin()` / `db_commit()` | Start / commit a transaction. |
| `db_upsert_auction(A)` / `db_update_auction(A)` | Write a full row / changed fields. |
| `db_insert_payout(ckey, amount)` | Store a payout. |
| `db_claim_payouts(ckey)` | Sum and delete stored payouts. |
| `db_load_unclaimed(ckey)` | Load unclaimed items for a player. |
| `row_to_auction(row)` | Build an `/auction_item` from a database row. |

### `/auction_item`

| Proc | Description |
|---|---|
| `has_bid()` | TRUE if anyone has bid. |
| `min_next_bid(increment_percent)` | Lowest bid accepted next. |
| `is_expired()` | TRUE once `world.realtime >= expires_at`. |

---

## Known limitations

- **No player interface yet.** The procs exist, but there are no verbs or panels.
- **Memory only until the database is on.** See *Turning the database on*.
- **Inventory convention.** Items go into `inventory` without a key, the same way
  `/item/verb/Get()` does it. `RespondItem` looks items up by id (`inventory[item_id]`).
  If inventory becomes keyed by id, update `create_auction()` and `give_item()`.
- **Bid money is taken immediately.** If the server crashes before a refund is written
  to the database, the refund is lost. Payouts are written every `update()` to keep
  that window short.
