# Spring Boot integration

Contract and drop-in module guidance for the **existing** Takemyhelp Spring Boot backend (Java 21).

- This is NOT a second backend. It holds the API contract, DTOs, SQL migrations and a package (`com.takemyhelp.maps`) to be merged into the existing service.
- Business logic (users, orders, workers) stays in the existing backend.
- PostGIS is the source of truth; Redis only holds temporary live worker locations.
