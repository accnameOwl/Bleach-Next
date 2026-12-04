
var
	AUCTION_ACTIVE  	= 1
	AUCTION_SOLD  		= 2
	AUCTION_CANCELLED  	= 3

	AUCTION_DB_PATH		= "../db/auctioneer.db"


auction_item
	var
		id 		= 0
		state	= AUCTION_ACTIVE

		tmp/item/item
		item_type
		item_name
		item_data
		
		seller_ckey
		seller_name
		
		start_price		= 0
		buyout_price	= 0
		bid				= 0
		bidder_ckey
		bidder_name
		
		created_at		= -1#INF
		expires_at		= -1#INF
		closed_at		= -1#INF

		recipient_ckey
		claimed

	proc
		has_bid()
			return (bid > 0)
		
		min_next_bid(increment_percent)
			if(!has_bid())
				return start_price
			
			return bid + max(1, round(bid * increment_percent))

		is_expired()
			return world.realtime => expires_at



config
	auctioneer
		var
			// ! Gathered from "dependencies/auctioneer.json" at /auctioneer/New()
			update_interval		// deciseconds between update() runs
			chunk_size			// rows written to the database per chunk
			default_duration	// 24 hours, in deciseconds
			max_duration		// 72 hours max pr. auction
			min_bid_increment	// each bid must be at least 5% (and at least 1) above the last
	
		// /config/New() creates every sub-config; override so this one doesn't.
		New()

			// ? Smort

json/template/auction_config
	var
		update_interval
		chunk_size
		default_duration
		max_duration
		min_bid_increment

auctioneer
	parent_type = /ticker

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

	New()

		// load config settings
		var/json/template/auction_config/import_data = new
		import_data.import("dependencies/auctioneer.json").push(src)

	Tick()
		async update()

	proc

		// * returns: debug.ERR_NULL or /auction_item
		create_auction(mob/player/seller, item/I, start_price, buyout_price = 0, duration)

			if(!seller || !I)
				debug.warn("/auctioneer/create_function:<t>Couldn't establish item or seller")
				return debug.ERR_NULL
			
			if(!(I in seller.inventory))
				seller.client?.chat("auction", "you don't have that item.")
				return debug.ERR_NULL

			if(I in seller.equipped_items)
				seller.client?.chat("auction", "Unequip [I.name] before selling it.")
				return debug.ERR_NULL

			start_price = max(1, round(start_price))
			buyout_price = max(0, round(buyout_price))
			if(buyout_price && buyout_price < start_price)
				seller.client?.chat("auction", "The buyout price can't be lower than the starting price.")
				return debug.ERR_NULL
		
			if(!duration)
				duration = config.default_duration
			duration = clamp(duration, 600, config.max_duration)

			// handle item destruction at GC level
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

			seller.client?.chat("auction", "Listed [A.item_name] for [start_price].")
			return A

		get_auction(id)
			return auctions["[id]"]
		
		place_bid(mob/player/bidder, id, amount)
			if(!bidder)
				return FALSE
			
			var/auction_item/A = get_aucton(id)
			if(!A || A.state != AUCTION_ACTIVE || A.is_expired())
				bidder.client?.chat("auction", "That auction is no longer available.")
				return FALSE
			
			if(bidder.ckey == A.seller_ckey)
				bidder.client?.chat("auction, "You can't bid on your own auction.")
				return FALSE
			
			if(bidder.ckey == A.bidder_ckey)
				bidder.client?.chat("auction", "You are already the highest bidder.")
				return FALSE
			
			amount = round(amount)
			
			// cap to buyout.
			if(A.buyout_price)
				amount = min(amount, A.buyout_price)
			

			var/minimum = A.min_next_bid(config.min_bid_increment)
			if(amount < minimum)
				bidder.client?.chat("auction", "The minimum bid is [minimum]")
				return FALSE
			if(bidder.money < amount)
				bidder.client?.chat("auction", "You can't afford that bid.")
				return FALSE
			
			bidder.money -= amount
			bidder.client?.dirty_stat("money")

			if(A.has_bid())
				give_cash(A.bidder_ckey, A.bid, "You were outbid on [A.item_name]. [A.bid] was returned to you.")
			
			A.bid = amount
			A.bidder_ckey = bidder.ckey
			A.bidder_name = bidder.name
			bidder.client?.chat("auction", "You bid [amount] on [A.item_name].")

			if(A.buyout_price && amount >= A.buyout_price)
				sell(A)
			else
				updated_items |= A
			
			return TRUE
		
		cancel_auction(mob/player/by, id)
			if(!by)
				return FALSE
			
			var/auction_item/A = get_auction(id)
			if(!A || A.state != AUCTION_ACTIVE)
				return FALSE
			
			var/is_seller = (by.ckey == A.seller_ckey)
			if(!is_seller && !by.admin)
				by.client?.chat("auciton","That isn't your auction.")
				return FALSE
			// prevent canceling bidded items,
			// ! Items with bids are LOCKED
			if(is_seller && !by.admin && A.has_bid())
				by.client?.chat("auction", "You can't cancel an auction that has bids.")
				return FALSE
			
			cancel(A)
			return TRUE
		

		sell(auction_item/A)
			close(A, AUCTION_SOLD, A.bidder_ckey)
			sold_items += A

			give_cash(A.seller_ckey, A.bid, "Your [A.item_name] sold for [A.bid].")
			deliver_item(A)

		cancel(auction_item/A)
			if(A.has_bid())
				give_cash(A.bidder_ckey, A.bid, "The auction for [A.item_name] was cancelled. [A.bid] was returned.")
			close(A, AUCTION_CANCELLED, A.seller_ckey)

			deliver_item(A)
		
		close(auction_item/A, state, recipient)
			A.state = state
			A.closed_at = world.realtime
			A.recipient_ckey = recipient
			auctions -= "[A.id]"			// force stringtype
			updated_items -= A
		
		close_expired()
			set background = 1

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
		

		find_player(ckey)
			for(var/mob/player/p in global.online_players)
				if(p.ckey == ckey)
					return p
			return null

		give_cash(ckey, amount, message)
			if(!ckey || amount <= 0)
				return
			
			var/mob/player/p = find_player(ckey)
			if(p && p.client)
				p.money += amount
				p.client?.dirty_stat("money")
				if(message)
					p.client?.chat("auction", message)
			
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
	

		update()
			
			// ! Not sure, maybe we should Not do it background, as it already writes in chunks.

			//set background = 1		// update() is called "async"(spawn) between chunks; don't stall world.Tick()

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
				debug.wException(EXCEPTION("Could not find DB or rows"))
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
				debug.wException(EXCEPTION("Could not find db for task \"flush_payouts()\""))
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