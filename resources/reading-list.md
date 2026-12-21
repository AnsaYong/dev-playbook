# Reading list

Last collected 2026-12-16. Primary documentation and well-known articles, by topic. "Stage" shows
where the playbook makes a related choice.

## Fundamentals and trade-offs

| Link | Topic | Stage |
|---|---|---|
| [CAP theorem (IBM)](https://www.ibm.com/think/topics/cap-theorem) | Consistency against availability when a network splits | 02 |
| [Eventual consistency (IBM)](https://www.ibm.com/think/topics/eventual-consistency) | What "eventually" means for readers | 02 |
| [Well-Architected Framework (Amazon Web Services)](https://docs.aws.amazon.com/wellarchitected/latest/framework/welcome.html) | Checklist-style design review pillars | 02, 08 |
| [Computer science self-study guide](https://teachyourselfcs.com/) | Reading order for the basics | Self-study |
| [Distributed systems course (MIT 6.5840)](https://pdos.csail.mit.edu/6.5840/) | Lectures and labs on replication and consensus | Self-study |

## Networking

| Link | Topic |
|---|---|
| [HTTP (MDN)](https://developer.mozilla.org/en-US/docs/Web/HTTP) | Methods, headers, caching, status codes |
| [TCP/IP (Cloudflare)](https://www.cloudflare.com/learning/ddos/glossary/tcp-ip/) | How connections work |
| [DNS (Cloudflare)](https://www.cloudflare.com/learning/dns/what-is-dns/) | Name lookup |
| [WebSockets (MDN)](https://developer.mozilla.org/en-US/docs/Web/API/WebSockets_API) | Two-way connections from a browser |
| [gRPC introduction](https://grpc.io/docs/what-is-grpc/introduction/) | Typed remote calls |
| [Load balancing (Nginx)](https://www.nginx.com/resources/glossary/load-balancing/) | Spreading traffic across servers |
| [Content delivery networks (Cloudflare)](https://www.cloudflare.com/learning/cdn/what-is-a-cdn/) | Serving static content close to users |

## Databases

| Link | Topic | Stage |
|---|---|---|
| [Relational and non-relational databases (MongoDB)](https://www.mongodb.com/resources/compare/relational-vs-non-relational-databases) | Choosing between them | 02 |
| [Indexes (PostgreSQL)](https://www.postgresql.org/docs/current/indexes.html) | How indexes speed up reads | – |
| [Transactions (PostgreSQL)](https://www.postgresql.org/docs/current/tutorial-transactions.html) | All-or-nothing changes | – |
| [Partitioning (PostgreSQL)](https://www.postgresql.org/docs/current/ddl-partitioning.html) | Splitting a large table | – |
| [High availability (PostgreSQL)](https://www.postgresql.org/docs/current/high-availability.html) | Replication and failover | – |
| [Normalisation (IBM)](https://www.ibm.com/think/topics/database-normalization) | Removing duplicated data | – |
| [Sharding (MongoDB)](https://www.mongodb.com/docs/manual/sharding/) | Splitting data across servers | Reference only |
| [Consistent hashing (Toptal)](https://www.toptal.com/big-data/consistent-hashing) | Spreading keys when servers change | Reference only |

## Caching

| Link | Topic |
|---|---|
| [Caching overview (Amazon Web Services)](https://aws.amazon.com/caching/) | Why and where to cache |
| [Cache-aside pattern (Microsoft)](https://learn.microsoft.com/en-us/azure/architecture/patterns/cache-aside) | Load on a miss, then store |
| [Redis: get started](https://redis.io/docs/latest/develop/get-started/) | Basics |
| [Redis: eviction](https://redis.io/docs/latest/develop/reference/eviction/) | What is dropped when memory is full |
| [Redis: rate limiter](https://redis.io/docs/latest/develop/use/patterns/rate-limiter/) | Limiting requests per client |

## Messaging and distributed patterns

| Link | Topic |
|---|---|
| [Message queues (Amazon Web Services)](https://aws.amazon.com/message-queue/) | Why queue work |
| [Event-driven architecture (Amazon Web Services)](https://aws.amazon.com/event-driven-architecture/) | Reacting to events |
| [Publisher-subscriber (Microsoft)](https://learn.microsoft.com/en-us/azure/architecture/patterns/publisher-subscriber) | One event, many listeners |
| [Kafka documentation](https://kafka.apache.org/documentation/) | Event streaming |
| [RabbitMQ tutorials](https://www.rabbitmq.com/tutorials) | Queues and routing |
| [Dead-letter queues (Amazon Web Services)](https://docs.aws.amazon.com/Amazon Web ServicesSimpleQueueService/latest/SQSDeveloperGuide/sqs-dead-letter-queues.html) | Where failed messages go |
| [Event sourcing (Fowler)](https://martinfowler.com/eaaDev/EventSourcing.html) | Store changes, not state |
| [Command-query separation (Fowler)](https://martinfowler.com/bliki/CQRS.html) | Separate read and write models |
| [Saga pattern](https://microservices.io/patterns/data/saga.html) | Multi-service transactions |
| [API gateway pattern](https://microservices.io/patterns/apigateway.html) | One entry point for clients |
| [Client-side discovery](https://microservices.io/patterns/client-side-discovery.html) | Finding services |

## Reliability and operations

| Link | Topic | Stage |
|---|---|---|
| [Timeouts, retries and backoff with jitter (Amazon Web Services)](https://aws.amazon.com/builders-library/timeouts-retries-and-backoff-with-jitter/) | Retrying without a pile-up | – |
| [Safe retries with idempotent APIs (Amazon Web Services)](https://aws.amazon.com/builders-library/making-retries-safe-with-idempotent-APIs/) | Making repeats harmless | – |
| [Circuit breaker (Fowler)](https://martinfowler.com/bliki/CircuitBreaker.html) | Stop calling a failing dependency | – |
| [Implementing service level objectives (Google)](https://sre.google/workbook/implementing-slos/) | Targets and error budgets | 09 |
| [Prometheus overview](https://prometheus.io/docs/introduction/overview/) | Metrics | 09 |
| [OpenTelemetry documentation](https://opentelemetry.io/docs/) | Traces, metrics and logs | 09 |

## Security

| Link | Topic | Stage |
|---|---|---|
| [OWASP Cheat Sheet Series](https://cheatsheetseries.owasp.org/) | Practical guidance per topic | 08 |
