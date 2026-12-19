/*
	AUCTION HOUSE

	One global /auctioneer (`var/auctioneer/auctioneer`, bottom of this file) owns every auction.

	Flow:
		auctioneer.create_auction(seller, item, start_price, buyout, duration)  -> new auction
		auctioneer.place_bid(bidder, auction_id, amount)                        -> refunds the previous bidder
		auctioneer.cancel_auction(by, auction_id)                               -> cancelled
		auctioneer.update()  (from Tick)  closes expired auctions                -> sold / cancelled
		auctioneer.on_login(player)                                              -> pays out stored cash and items

	Bids are held in escrow: a bid takes the money from the bidder straight away.
	When someone is outbid, or a seller sells, the money goes to them through give_cash().
	If they are offline it is stored as a pending payout and paid when they log back in.
	Items work the same way: an item for an offline player waits in `unclaimed`.

	Changes are queued (new / updated / sold / cancelled / payouts) and written to the
	sqlite database in update(), in chunks.

	! DATABASE: every line that touches the database directly (opening it, Execute(),
	! reading rows, Close()) is commented out and marked `DB:`. Until it is set up,
	! `db` is null, every db_* proc does nothing, and all auction state, including
	! pending payouts and unclaimed items, lives only in memory and is lost on shutdown.
*/

#define AUCTION_ACTIVE		1
#define AUCTION_SOLD		2
#define AUCTION_CANCELLED	3

#define AUCTION_DB_PATH		"saves/auctionhouse.db"


auction_item
	var
		id = 0					// unique, assigned by the auctioneer

		state = AUCTION_ACTIVE

		// ... item ...
		tmp/item/item			// the actual object, held by the auction house while listed
		item_type				// type path, fallback for rebuilding the item
		item_name
		item_data				// savefile text export of the item, see /auctioneer/proc/serialize_item()

		// ... seller ...
		seller_ckey
		seller_name

		// ... pricing ...
		start_price = 0
		buyout_price = 0		// 0 = no buyout
		bid = 0					// current highest bid, 0 = no bids
		bidder_ckey
		bidder_name

		// ... time (world.realtime, so it survives reboots) ...
		created_at
		expires_at
		closed_at

		// ... delivery once closed ...
		recipient_ckey			// who gets the item: winning bidder when sold, seller when cancelled
		claimed = FALSE			// has the recipient received the item

	proc
		has_bid()
			return bid > 0

		min_next_bid(increment_percent)
			if(!has_bid())
				return start_price
			return bid + max(1, round(bid * increment_percent))

		is_expired()
			return world.realtime >= expires_at
		


config
	auctioneer
		var
			update_interval = 20		// deciseconds between update() runs
			chunk_size = 10				// rows written to the database per chunk
			default_duration = 864000	// 24 hours, in deciseconds
			max_duration = 2592000		// 72 hours
			min_bid_increment = 0.05	// each bid must be at least 5% (and at least 1) above the last
		// /config/New() creates every sub-config; override so this one doesn't.
		New()

// The template of auctioneer.json, whose one entry, "config", is set on /auctioneer's config.
// Keys it leaves out keep the defaults above.
json/table/auction_config
	var
		update_interval
		chunk_size
		default_duration
		max_duration
		min_bid_increment


auctioneer
	parent_type = /ticker	// world.Tick() calls Tick() on everything in `Tickers`

	var
		config/auctioneer/config = new

		last_update = -1
		tmp/updating = FALSE
		next_id = 1

		tmp/database/db

		// "id" -> /auction_item, every auction that is still active
		alist/auctions = alist()

		// closed auctions whose item has not been handed out yet. ckey -> list of /auction_item
		alist/unclaimed = alist()

		// cash owed to players who were offline. ckey -> amount
		// Only holds payouts that are not written to the database yet.
		alist/pending_payouts = alist()

		// ... changes not written to the database yet ...
		list/new_items = list()
		list/updated_items = list()		// new bids, items claimed
		list/sold_items = list()
		list/cancelled_items = list()

	Tick()
		async update()

	proc

		// ===================================================
		//  AUCTIONS
		// ===================================================

		create_auction(mob/player/seller, item/I, start_price, buyout_price = 0, duration)
			if(!seller || !I)
				return null
			if(!(I in seller.inventory))
				seller.client?.chat("log", "You don't have that item.")
				return null
			if(I in seller.equipped_items)
				seller.client?.chat("log", "Unequip [I.name] before selling it.")
				return null

			start_price = max(1, round(start_price))
			buyout_price = max(0, round(buyout_price))
			if(buyout_price && buyout_price < start_price)
				seller.client?.chat("log", "The buyout price can't be lower than the starting price.")
				return null

			if(!duration)
				duration = config.default_duration
			duration = clamp(duration, 600, config.max_duration)

			seller.inventory -= I
			I.loc = null

			var/auction_item/A = new
			A.id = next_id++
			A.item = I
			A.item_type = I.type
			A.item_name = I.name
			A.item_data = serialize_item(I)
			A.seller_ckey = seller.ckey
			A.seller_name = seller.name
			A.start_price = start_price
			A.buyout_price = buyout_price
			A.created_at = world.realtime
			A.expires_at = world.realtime + duration

			auctions["[A.id]"] = A
			new_items += A

			seller.client?.chat("log", "Listed [A.item_name] for [start_price].")
			return A

		get_auction(id)
			return auctions["[id]"]

		place_bid(mob/player/bidder, id, amount)
			if(!bidder)
				return FALSE
			var/auction_item/A = get_auction(id)
			if(!A || A.state != AUCTION_ACTIVE || A.is_expired())
				bidder.client?.chat("log", "That auction is no longer available.")
				return FALSE
			if(bidder.ckey == A.seller_ckey)
				bidder.client?.chat("log", "You can't bid on your own auction.")
				return FALSE
			if(bidder.ckey == A.bidder_ckey)
				bidder.client?.chat("log", "You are already the highest bidder.")
				return FALSE

			amount = round(amount)
			// bids above the buyout are capped to it
			if(A.buyout_price)
				amount = min(amount, A.buyout_price)

			var/minimum = A.min_next_bid(config.min_bid_increment)
			if(amount < minimum)
				bidder.client?.chat("log", "The minimum bid is [minimum].")
				return FALSE
			if(bidder.money < amount)
				bidder.client?.chat("log", "You can't afford that bid.")
				return FALSE

			// take the new bid into escrow
			bidder.money -= amount
			bidder.client?.dirty_stat("money")

			// refund the previous highest bidder, whether they are online or not
			if(A.has_bid())
				give_cash(A.bidder_ckey, A.bid, "You were outbid on [A.item_name]. [A.bid] was returned to you.")

			A.bid = amount
			A.bidder_ckey = bidder.ckey
			A.bidder_name = bidder.name
			bidder.client?.chat("log", "You bid [amount] on [A.item_name].")

			if(A.buyout_price && amount >= A.buyout_price)
				sell(A)
			else
				updated_items |= A
			return TRUE

		// The seller can cancel while there are no bids. Admins can always cancel;
		// a standing bid is then refunded.
		cancel_auction(mob/player/by, id)
			if(!by)
				return FALSE
			var/auction_item/A = get_auction(id)
			if(!A || A.state != AUCTION_ACTIVE)
				return FALSE

			var/is_seller = (by.ckey == A.seller_ckey)
			if(!is_seller && !by.admin)
				by.client?.chat("log", "That isn't your auction.")
				return FALSE
			if(is_seller && !by.admin && A.has_bid())
				by.client?.chat("log", "You can't cancel an auction that has bids.")
				return FALSE

			cancel(A)
			return TRUE

		// ---------------------------------------------------
		//  closing
		// ---------------------------------------------------

		sell(auction_item/A)
			close(A, AUCTION_SOLD, A.bidder_ckey)
			sold_items += A

			give_cash(A.seller_ckey, A.bid, "Your [A.item_name] sold for [A.bid].")
			deliver_item(A)

		cancel(auction_item/A)
			if(A.has_bid())
				give_cash(A.bidder_ckey, A.bid, "The auction for [A.item_name] was cancelled. [A.bid] was returned to you.")
			close(A, AUCTION_CANCELLED, A.seller_ckey)
			cancelled_items += A

			deliver_item(A)

		close(auction_item/A, state, recipient)
			A.state = state
			A.closed_at = world.realtime
			A.recipient_ckey = recipient
			auctions -= "[A.id]"
			updated_items -= A	// a closed auction writes its full row anyway

		// Ends auctions whose time ran out. Called by update().
		close_expired()
			var/list/expired = list()
			for(var/id in auctions)
				var/auction_item/A = auctions[id]
				if(A.is_expired())
					expired += A
			for(var/auction_item/A in expired)
				if(A.has_bid())
					sell(A)
				else
					// expired without bids: the item goes back to the seller
					cancel(A)

		// ===================================================
		//  PAYOUTS & DELIVERY
		// ===================================================

		find_player(ckey)
			for(var/mob/player/p in global.online_players)
				if(p.ckey == ckey)
					return p
			return null

		// Gives cash to a player now if online, otherwise stores it for their next login.
		give_cash(ckey, amount, message)
			if(!ckey || amount <= 0)
				return
			var/mob/player/p = find_player(ckey)
			if(p)
				p.money += amount
				p.client?.dirty_stat("money")
				if(message)
					p.client?.chat("log", message)
			else
				pending_payouts[ckey] = (pending_payouts[ckey] || 0) + amount

		// Hands the item of a closed auction to its recipient if online.
		// Otherwise it waits in `unclaimed` until they log in.
		deliver_item(auction_item/A)
			var/mob/player/p = find_player(A.recipient_ckey)
			if(p && give_item(p, A))
				return
			var/list/L = unclaimed[A.recipient_ckey]
			if(!L)
				L = list()
				unclaimed[A.recipient_ckey] = L
			L |= A

		give_item(mob/player/p, auction_item/A)
			var/item/I = A.item || deserialize_item(A)
			if(!I)
				return FALSE
			// same convention as /item/verb/Get()
			I.loc = p
			p.inventory += I
			A.item = null
			A.claimed = TRUE
			updated_items |= A
			if(A.state == AUCTION_SOLD)
				p.client?.chat("log", "You received [A.item_name] from the auction house.")
			else
				p.client?.chat("log", "[A.item_name] was returned to you from the auction house.")
			return TRUE

		// Called from /mob/player/Login(): pays out everything stored while the player was offline.
		on_login(mob/player/p)
			if(!p?.ckey)
				return
			var/ckey = p.ckey

			// ... cash ...
			var/amount = pending_payouts[ckey] || 0
			pending_payouts -= ckey
			amount += db_claim_payouts(ckey)
			if(amount > 0)
				p.money += amount
				p.client?.dirty_stat("money")
				p.client?.chat("log", "The auction house paid you [amount] while you were away.")

			// ... items ...
			db_load_unclaimed(ckey)
			var/list/L = unclaimed[ckey]
			if(L)
				for(var/auction_item/A in L.Copy())
					if(give_item(p, A))
						L -= A
				if(!L.len)
					unclaimed -= ckey

		// ===================================================
		//  ITEM SERIALIZATION
		// ===================================================

		serialize_item(item/I)
			var/savefile/S = new
			S["item"] << I
			return S.ExportText("/")

		deserialize_item(auction_item/A)
			if(A.item_data)
				var/savefile/S = new
				S.ImportText("/", A.item_data)
				var/item/I
				S["item"] >> I
				if(I)
					return I
			if(A.item_type)
				var/path = text2path("[A.item_type]")
				if(path)
					return new path
			return null

		// ===================================================
		//  UPDATE LOOP
		// ===================================================

		update()
			set waitfor = 0		// update() sleeps between chunks; don't stall world.Tick()

			if(updating)
				return
			if(world.time <= last_update + config.update_interval)
				return
			last_update = world.time
			updating = TRUE

			try
				close_expired()

				// Payouts are written first and in one go (no sleeping), so a player who logs in
				// can't miss cash that is half-way between memory and the database.
				flush_payouts()

				// Take each queue and empty it. Changes made while this runs land in the
				// fresh queues and are written on the next update.
				var/list/inserts = new_items
				new_items = list()
				var/list/updates = updated_items
				updated_items = list()
				var/list/closed = sold_items + cancelled_items
				sold_items = list()
				cancelled_items = list()

				// a closed auction writes its full row, so it doesn't need an insert or update too
				inserts -= closed
				updates -= inserts
				updates -= closed
				write_chunked(inserts + closed, "upsert")
				write_chunked(updates, "update")
			catch(var/exception/e)
				debug.exception(e)

			updating = FALSE

		// Writes `rows` to the database, chunk_size rows per transaction.
		write_chunked(list/rows, mode)
			if(!db || !rows.len)
				return
			var/i = 1
			while(i <= rows.len)
				var/list/chunk = rows.Copy(i, min(i + config.chunk_size, rows.len + 1))
				db_begin()
				for(var/auction_item/A in chunk)
					if(mode == "upsert")
						db_upsert_auction(A)
					else
						db_update_auction(A)
				db_commit()
				i += config.chunk_size
				if(i <= rows.len)
					sleep(10/world.fps)

		// Moves pending payouts from memory into the database.
		// Without a database they stay in memory, otherwise they'd be lost.
		flush_payouts()
			if(!db || !pending_payouts.len)
				return
			db_begin()
			for(var/ckey in pending_payouts)
				db_insert_payout(ckey, pending_payouts[ckey])
			db_commit()
			pending_payouts = alist()

		// Called from world/Del(): writes everything still queued, without sleeping.
		save_and_close()
			close_expired()
			flush_payouts()
			if(db)
				var/list/closed = sold_items + cancelled_items
				var/list/inserts = new_items - closed
				var/list/updates = updated_items - inserts - closed
				db_begin()
				for(var/auction_item/A in inserts + closed)
					db_upsert_auction(A)
				for(var/auction_item/A in updates)
					db_update_auction(A)
				db_commit()
				// DB: db.Close()
			new_items = list()
			updated_items = list()
			sold_items = list()
			cancelled_items = list()

		// ===================================================
		//  DATABASE
		// ===================================================

		// Runs a query and reports errors. Every query goes through here.
		db_execute(database/query/q)
			if(!db || !q)
				return FALSE
			// DB: q.Execute(db)
			// DB: if(q.ErrorMsg())
			// DB: 	debug.error("auctionhouse: [q.ErrorMsg()]")
			// DB: 	return FALSE
			return TRUE

		db_begin()
			db_execute(new/database/query("BEGIN TRANSACTION"))

		db_commit()
			db_execute(new/database/query("COMMIT"))

		// Sets the settings from auctioneer.json on `config`. returns TRUE if it had them.
		// Called from world/New().
		load_config()
			return !!json_auction_config.apply("config", config)

		// Opens the database, creates the tables and loads active auctions.
		// Called from world/New().
		load()
			// DB: db = new/database(AUCTION_DB_PATH)
			if(!db)
				return FALSE

			db_execute(new/database/query({"
				CREATE TABLE IF NOT EXISTS auctions (
					id				INTEGER PRIMARY KEY,
					state			INTEGER NOT NULL,
					item_type		TEXT,
					item_name		TEXT,
					item_data		TEXT,
					seller_ckey		TEXT NOT NULL,
					seller_name		TEXT,
					start_price		INTEGER NOT NULL,
					buyout_price	INTEGER NOT NULL DEFAULT 0,
					bid				INTEGER NOT NULL DEFAULT 0,
					bidder_ckey		TEXT,
					bidder_name		TEXT,
					created_at		REAL,
					expires_at		REAL,
					closed_at		REAL,
					recipient_ckey	TEXT,
					claimed			INTEGER NOT NULL DEFAULT 0
				)"}))
			db_execute(new/database/query("CREATE INDEX IF NOT EXISTS auctions_state ON auctions(state)"))
			db_execute(new/database/query("CREATE INDEX IF NOT EXISTS auctions_recipient ON auctions(recipient_ckey, claimed)"))
			db_execute(new/database/query({"
				CREATE TABLE IF NOT EXISTS payouts (
					id			INTEGER PRIMARY KEY AUTOINCREMENT,
					ckey		TEXT NOT NULL,
					amount		INTEGER NOT NULL,
					created_at	REAL
				)"}))
			db_execute(new/database/query("CREATE INDEX IF NOT EXISTS payouts_ckey ON payouts(ckey)"))

			// continue numbering after the highest id ever used
			var/database/query/q = new("SELECT MAX(id) FROM auctions")
			// DB: if(db_execute(q) && q.NextRow())
			// DB: 	next_id = (text2num(q.GetColumn(1)) || 0) + 1

			// load every active auction
			q = new("SELECT * FROM auctions WHERE state = ?", AUCTION_ACTIVE)
			// DB: if(db_execute(q))
			// DB: 	while(q.NextRow())
			// DB: 		var/auction_item/A = row_to_auction(q.GetRowData())
			// DB: 		auctions["[A.id]"] = A

			return TRUE

		// Writes the full row. Used for new auctions and for closed ones.
		db_upsert_auction(auction_item/A)
			db_execute(new/database/query({"
				INSERT OR REPLACE INTO auctions
					(id, state, item_type, item_name, item_data, seller_ckey, seller_name,
					 start_price, buyout_price, bid, bidder_ckey, bidder_name,
					 created_at, expires_at, closed_at, recipient_ckey, claimed)
				VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)"},
				A.id, A.state, "[A.item_type]", A.item_name, A.item_data, A.seller_ckey, A.seller_name,
				A.start_price, A.buyout_price, A.bid, A.bidder_ckey, A.bidder_name,
				A.created_at, A.expires_at, A.closed_at, A.recipient_ckey, A.claimed))

		// Writes only the fields that change after listing.
		db_update_auction(auction_item/A)
			db_execute(new/database/query({"
				UPDATE auctions
				SET state = ?, bid = ?, bidder_ckey = ?, bidder_name = ?,
					closed_at = ?, recipient_ckey = ?, claimed = ?
				WHERE id = ?"},
				A.state, A.bid, A.bidder_ckey, A.bidder_name,
				A.closed_at, A.recipient_ckey, A.claimed, A.id))

		db_insert_payout(ckey, amount)
			db_execute(new/database/query(
				"INSERT INTO payouts (ckey, amount, created_at) VALUES (?,?,?)",
				ckey, amount, world.realtime))

		// Returns the cash stored in the database for `ckey` and deletes it.
		db_claim_payouts(ckey)
			. = 0
			if(!db)
				return
			db_begin()
			var/database/query/q = new("SELECT COALESCE(SUM(amount), 0) FROM payouts WHERE ckey = ?", ckey)
			// DB: if(db_execute(q) && q.NextRow())
			// DB: 	. = text2num(q.GetColumn(1)) || 0
			db_execute(new/database/query("DELETE FROM payouts WHERE ckey = ?", ckey))
			db_commit()

		// Loads closed auctions whose item `ckey` has not received yet into `unclaimed`.
		db_load_unclaimed(ckey)
			if(!db)
				return
			var/list/L = unclaimed[ckey] || list()
			var/database/query/q = new(
				"SELECT * FROM auctions WHERE recipient_ckey = ? AND claimed = 0 AND state != ?",
				ckey, AUCTION_ACTIVE)
			// DB: if(db_execute(q))
			// DB: 	while(q.NextRow())
			// DB: 		var/auction_item/A = row_to_auction(q.GetRowData())
			// DB: 		// skip anything already waiting in memory
			// DB: 		var/known = FALSE
			// DB: 		for(var/auction_item/B in L)
			// DB: 			if(B.id == A.id)
			// DB: 				known = TRUE
			// DB: 		if(!known)
			// DB: 			L += A
			if(L.len)
				unclaimed[ckey] = L

		row_to_auction(list/row)
			var/auction_item/A = new
			A.id = text2num(row["id"])
			A.state = text2num(row["state"])
			A.item_type = row["item_type"]
			A.item_name = row["item_name"]
			A.item_data = row["item_data"]
			A.seller_ckey = row["seller_ckey"]
			A.seller_name = row["seller_name"]
			A.start_price = text2num(row["start_price"])
			A.buyout_price = text2num(row["buyout_price"])
			A.bid = text2num(row["bid"])
			A.bidder_ckey = row["bidder_ckey"]
			A.bidder_name = row["bidder_name"]
			A.created_at = text2num(row["created_at"])
			A.expires_at = text2num(row["expires_at"])
			A.closed_at = text2num(row["closed_at"])
			A.recipient_ckey = row["recipient_ckey"]
			A.claimed = text2num(row["claimed"])
			return A


var/auctioneer/auctioneer = new
