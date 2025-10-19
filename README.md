# Wolverine Project - Kafka & Grafana Integration

This project demonstrates a complete setup of Wolverine with Kafka messaging and Grafana monitoring.

## Architecture

- **Wolverine**: Message handling framework for .NET
- **Kafka**: Distributed event streaming platform
- **Grafana**: Metrics visualization and monitoring
- **Prometheus**: Metrics collection and storage
- **OpenTelemetry**: Instrumentation for metrics export

## Services

| Service | URL | Credentials | Description |
|---------|-----|-------------|-------------|
| Grafana | http://localhost:3000 | admin / admin | Dashboards and monitoring |
| Prometheus | http://localhost:9090 | - | Metrics explorer |
| Kafka UI | http://localhost:8085 | - | Browse topics, partitions, messages |
| Kafka Exporter | http://localhost:9308/metrics | - | Kafka metrics for Prometheus |
| Wolverine App | http://localhost:8888 | - | Main application with /metrics endpoint |
| Kafka Bootstrap | localhost:9094 | - | Connect from local Wolverine app |

## Getting Started

### Prerequisites

- Docker and Docker Compose
- .NET 9.0 SDK (for local development)

### Running with Docker Compose

1. Start all services:
```bash
docker-compose up -d
```

> **📁 Data Persistence**: On first run, Docker will create a `./data/` directory to persist all container data (Kafka messages, Prometheus metrics, Grafana dashboards, etc.). This ensures your data survives container restarts. See [DATA_VOLUMES.md](DATA_VOLUMES.md) for backup, restore, and management details.

2. Check service status:
```bash
docker-compose ps
```

3. View logs:
```bash
docker-compose logs -f test-app
```

### Running Locally

1. Start infrastructure (Kafka, Prometheus, Grafana):
```bash
docker-compose up -d zookeeper kafka kafka-exporter prometheus grafana kafka-ui
```

2. Run the application locally:
```bash
dotnet run
```

The app will be available at http://localhost:5111

## Testing the Integration

### 1. Send a Message to Kafka

Using curl:
```bash
curl -X POST http://localhost:8888/orders/$(uuidgen)/process
```

Or using PowerShell:
```powershell
$orderId = [guid]::NewGuid()
Invoke-WebRequest -Method POST -Uri "http://localhost:8888/orders/$orderId/process"
```

### 2. View Messages in Kafka UI

1. Open http://localhost:8085
2. Navigate to Topics → orders
3. View messages in the topic

### 3. Monitor in Grafana

1. Open http://localhost:3000
2. Login with admin/admin
3. Navigate to Dashboards → Wolverine & Kafka Monitoring
4. View real-time metrics:
   - HTTP request rate
   - HTTP latency (P95)
   - Kafka consumer lag
   - Kafka message rate

### 4. Query Metrics in Prometheus

1. Open http://localhost:9090
2. Try these queries:
   - `rate(http_server_requests_received_total[5m])` - HTTP request rate
   - `kafka_consumergroup_lag` - Consumer lag
   - `kafka_topic_partition_current_offset` - Topic offsets

## Configuration

### Kafka Configuration

The Kafka configuration is in `Program.cs`:

```csharp
opts.UseKafka(bootstrap)
    .ConfigureClient(client => { /* client config */ })
    .ConfigureConsumers(consumer => { /* consumer config */ })
    .ConfigureProducers(producer => { /* producer config */ });
```

### Message Publishing

Messages are published to Kafka topics:

```csharp
opts.PublishMessage<ProcessOrder>().ToKafkaTopic("orders");
```

### Message Consumption

Messages are consumed from Kafka topics:

```csharp
opts.ListenToKafkaTopic("orders")
    .ConfigureConsumer(config =>
    {
        config.GroupId = "orders-consumer";
        config.BootstrapServers = bootstrap;
    });
```

### Error Handling

Retry policy for timeout exceptions:

```csharp
opts.Policies.OnException<TimeoutException>().RetryTimes(3);
```

## Monitoring

### OpenTelemetry Metrics

The application exports metrics to Prometheus via OpenTelemetry:

- ASP.NET Core instrumentation (HTTP requests, latency)
- HTTP client instrumentation
- Runtime instrumentation (GC, thread pool, etc.)

### Prometheus Scraping

Prometheus scrapes metrics from:
- Wolverine app: `http://test-app:8888/metrics`
- Kafka exporter: `http://kafka-exporter:9308`

### Grafana Dashboards

Pre-configured dashboard includes:
- HTTP Request Rate
- HTTP P95 Latency
- Kafka Consumer Lag
- Kafka Message Rate

## API Endpoints

### Health Check
```
GET /
```

### Process Order
```
POST /orders/{orderId}/process
```

### Get Order
```
GET /orders/{orderId}
```

### Metrics
```
GET /metrics
```

## Message Handlers

### ProcessOrderHandler

Handles `ProcessOrder` messages from Kafka:

```csharp
public class ProcessOrderHandler
{
    public Task Handle(ProcessOrder msg)
    {
        // Process the order
        return Task.CompletedTask;
    }
}
```

## Troubleshooting

### Kafka Connection Issues

If the app can't connect to Kafka:
1. Ensure Kafka is running: `docker-compose ps kafka`
2. Check Kafka logs: `docker-compose logs kafka`
3. Verify bootstrap server configuration

### No Metrics in Grafana

1. Check Prometheus targets: http://localhost:9090/targets
2. Verify all targets are "UP"
3. Check Prometheus configuration in `infra/prometheus.yml`

### Consumer Lag Growing

If consumer lag is increasing:
1. Check handler performance
2. Scale consumers (add more instances)
3. Review error logs

## Cleanup

Stop and remove all containers:
```bash
docker-compose down
```

Remove volumes (data will be lost):
```bash
docker-compose down -v
```

## Development

### Build
```bash
dotnet build
```

### Run Tests
```bash
dotnet test
```

### Build Docker Image
```bash
docker build -t wolverine-project .
```

## References

- [Wolverine Documentation](https://wolverinefx.net/)
- [Wolverine Kafka Transport](https://wolverinefx.net/guide/messaging/transports/kafka)
- [OpenTelemetry .NET](https://opentelemetry.io/docs/instrumentation/net/)
- [Grafana Documentation](https://grafana.com/docs/)
- [Prometheus Documentation](https://prometheus.io/docs/)

