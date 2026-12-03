# Project TODO – BYOND Server Modernization

## 1. Auction System
- [ ] Implement an in-game auction system.
- [ ] Support item listings and auctions.
- [ ] Implement bidding and bid management.
- [ ] Handle auction expiration and item transfers.
- [ ] Persist auction history and transaction records.

## 2. Auction Browser Interface
- [ ] Build a browser-based interface for inspecting auctions.
- [ ] Display currently auctioned items.
- [ ] Display current bids and bidding history.
- [ ] Show auction status and remaining time.
- [ ] Provide item details and relevant metadata.
- [ ] Implement a backend connection to retrieve auction data.

## 3. SQLite Integration
- [ ] Implement SQLite integration.
- [ ] Establish a common database access layer.
- [ ] Implement database connection and query management.
- [ ] Handle database initialization and schema migrations.
- [ ] Implement error handling and logging.

## 4. Database Architecture
- [ ] Configure a diverse set of SQLite databases, separated by responsibility:
  - [ ] Auction House (AH)
  - [ ] Chat
  - [ ] Item Storage
  - [ ] Additional databases as required.
- [ ] Define database schemas and relationships.
- [ ] Establish data ownership and access rules.
- [ ] Implement backup and recovery procedures.

## 5. Chat System Rewrite
- [ ] Rewrite the existing chat system.
- [ ] Replace game-runtime memory storage with SQLite persistence.
- [ ] Persist chat messages.
- [ ] Implement chat history retrieval.
- [ ] Support historical message loading.
- [ ] Ensure messages survive server restarts.
- [ ] Review performance and database write concurrency.

## 6. Docker & Launch Configuration
- [ ] Create a Docker-based launch configuration.
- [ ] Configure the BYOND DreamDaemon environment.
- [ ] Configure database storage and persistent volumes.
- [ ] Configure application startup dependencies.
- [ ] Configure networking and exposed ports.
- [ ] Implement automatic restart policies.
- [ ] Add environment-based configuration.

## 7. Build Output & Deployment
- [ ] Create a dedicated build output directory.
- [ ] Include the Docker configuration in the build output.
- [ ] Generate a `docker-compose.yml`.
- [ ] Include required configuration files.
- [ ] Include database initialization scripts.
- [ ] Include deployment documentation.
- [ ] Ensure the output directory can be deployed independently.

## 8. JavaScript Frontend Framework
- [ ] Create a JavaScript framework import file.
- [ ] Integrate the framework with the BYOND browser interface.
- [ ] Implement a frontend representation of in-game items.
- [ ] Add hover-based item tooltips.
- [ ] Display item names, descriptions, icons and metadata.
- [ ] Support item inspection and detailed views.
- [ ] Establish a reusable interface for future browser-based features.

---

## Suggested Implementation Order

1. [ ] SQLite integration and database architecture.
2. [ ] Database persistence layer.
3. [ ] Chat system rewrite.
4. [ ] JavaScript frontend framework.
5. [ ] In-game item inspection interface.
6. [ ] Auction backend.
7. [ ] Auction browser interface.
8. [ ] Docker launch configuration.
9. [ ] Build output and deployment automation.
10. [ ] Integration testing and documentation.

## Completion Criteria

- [ ] All persistent systems use SQLite rather than relying on game-runtime memory.
- [ ] Database files persist across server restarts and container rebuilds.
- [ ] Auction functionality works both in-game and through the browser interface.
- [ ] Item information can be inspected through frontend tooltips.
- [ ] The entire server environment can be launched using Docker Compose.
- [ ] A clean build output contains everything required for deployment.
