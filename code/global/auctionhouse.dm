
auction_item


config
	auctioneer
		var
			update_interval = 20
			chunk_size = 10 		// does 10 items pr. chunk.


auctioneer

	var
		config/auctioneer/config = new

		last_update = -1

		list/auctions = list()
		
	proc
		
		update()
			if(world.time <= last_update + config.update_interval)
				return

			if(!auctions.len)
				return

			// avoid strange issues if items are added while updating. 
			// force them out of current updateloop
			var/list/snapshot = auctions.Copy()


			if(snapshot.len <= config.chunk_size)
				// update the whole thing
				// db.query(snapshot)
				return
			
			var/i = 1
			while(i <= snapshot.len)
				var/list/l = snapshot.Copy(i, min(i + config.chunk_size, snapshot.len+1))
				
				// db.query(l)

				i += config.chunk_size

				sleep(10/world.fps)