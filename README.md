# play-with-containers

Docker Compose microservices project with an API gateway, inventory service, billing service, PostgreSQL databases, and RabbitMQ queue.

## Architecture

```
Host
  |
  | http://localhost:3000
  v
api-gateway-app:3000
  | HTTP proxy                 | AMQP publish
  v                            v
inventory-app:8080          rabbit-queue:5672
  |                            ^
  v                            |
inventory-db:5432          billing-app:8080
                               |
                               v
                         billing-db:5432
```

Only `api-gateway-app` publishes a host port. All other containers communicate on the private `play-with-containers` Docker network.

## Services

| Service           | Image             | Purpose                                                                              |
| ----------------- | ----------------- | ------------------------------------------------------------------------------------ |
| `api-gateway-app` | `api-gateway-app` | Public API on port `3000`; proxies inventory requests and publishes billing messages |
| `inventory-app`   | `inventory-app`   | Flask CRUD API on internal port `8080`                                               |
| `billing-app`     | `billing-app`     | RabbitMQ consumer plus health/order inspection API on internal port `8080`           |
| `inventory-db`    | `inventory-db`    | PostgreSQL for inventory data on internal port `5432`                                |
| `billing-db`      | `billing-db`      | PostgreSQL for billing data on internal port `5432`                                  |
| `rabbit-queue`    | `rabbit-queue`    | RabbitMQ queue on internal port `5672`                                               |

All images are built locally from Debian `12-slim`, the penultimate stable Debian release after Debian 13.

## Volumes

| Volume            | Mounted by        | Purpose                                         |
| ----------------- | ----------------- | ----------------------------------------------- |
| `inventory-db`    | `inventory-db`    | Inventory PostgreSQL data                       |
| `billing-db`      | `billing-db`      | Billing PostgreSQL data                         |
| `api-gateway-app` | `api-gateway-app` | Gateway log files at `/var/log/api-gateway-app` |

## Prerequisites

- Docker
- Docker Compose plugin

Check your installation:

```bash
docker --version
docker compose version
```

## Configuration

Create your local `.env` file from the example:

```bash
cp .env.example .env
```

Edit the passwords in `.env` before running the stack. The real `.env` file is ignored by Git.

Important host names must stay as Docker service names:

```env
INVENTORY_DB_HOST=inventory-db
BILLING_DB_HOST=billing-db
RABBITMQ_HOST=rabbit-queue
INVENTORY_API_URL=http://inventory-app:8080
```

## Run

Build and start all containers:

```bash
docker compose up --build -d
```

Show status:

```bash
docker compose ps
```

View logs:

```bash
docker compose logs -f api-gateway-app
docker compose logs -f inventory-app
docker compose logs -f billing-app
```

Stop containers:

```bash
docker compose down
```

Stop containers and delete persisted volumes:

```bash
docker compose down -v
```

## API Usage

Base URL:

```text
http://localhost:3000
```

Health check:

```bash
curl http://localhost:3000/health
```

Create a movie:

```bash
curl -X POST http://localhost:3000/api/movies \
  -H "Content-Type: application/json" \
  -d '{"title":"Inception","description":"A mind-bending thriller"}'
```

List movies:

```bash
curl http://localhost:3000/api/movies
```

Update a movie:

```bash
curl -X PUT http://localhost:3000/api/movies/1 \
  -H "Content-Type: application/json" \
  -d '{"title":"Inception","description":"Updated description"}'
```

Delete a movie:

```bash
curl -X DELETE http://localhost:3000/api/movies/1
```

Publish a billing order:

```bash
curl -X POST http://localhost:3000/api/billing \
  -H "Content-Type: application/json" \
  -d '{"user_id":"3","number_of_items":"5","total_amount":"180"}'
```

The gateway publishes the billing payload to RabbitMQ. `billing-app` consumes the message and stores it in the `orders` table in `billing-db`.

## OpenAPI

- **Spec:** The API schema is available at `openapi.yaml` in the project root.
- **Server:** The spec is configured for `http://localhost:3000` (the `api-gateway-app` service).
- You can load the spec in tools like Swagger UI, Stoplight, or Postman to explore the API.

## Useful Audit Commands

Confirm that only the gateway has a host port:

```bash
docker compose ps
```

Inspect the private network:

```bash
docker network inspect play-with-containers
```

Inspect volumes:

```bash
docker volume ls
docker volume inspect inventory-db billing-db api-gateway-app
```

Open a shell in a container:

```bash
docker compose exec api-gateway-app sh
docker compose exec inventory-db sh
```

Query persisted inventory data:

```bash
docker compose exec inventory-db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT * FROM movies;"'
```

Query persisted billing data:

```bash
docker compose exec billing-db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT * FROM orders;"'
```

## Project Structure

```text
.
├── docker-compose.yaml
├── .env.example
├── README.md
├── srcs
│   ├── api-gateway-app
│   ├── billing-app
│   ├── billing-db
│   ├── inventory-app
│   ├── inventory-db
│   └── rabbit-queue
├── openapi.yaml
└── postman_collection.json
```
