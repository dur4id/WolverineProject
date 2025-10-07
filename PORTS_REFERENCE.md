# Ports Reference Guide

Quick reference for all service ports in the Wolverine + Kafka stack.

## Service Ports

| Service | Port | Protocol | Purpose | Access From |
|---------|------|----------|---------|-------------|
| **Zookeeper** | 2181 | TCP | Zookeeper client connections | Kafka, internal services |
| **Kafka Broker** | 9092 | TCP | **Kafka broker (internal)** | Docker containers |
| **Kafka Broker** | 9094 | TCP | **Kafka broker (external)** | Host machine, local apps |
| **Kafka Exporter** | 9308 | HTTP | Prometheus metrics endpoint | Prometheus |
| **Prometheus** | 9090 | HTTP | Prometheus UI & API | Browser, Grafana |
| **Grafana** | 3000 | HTTP | Grafana dashboards | Browser |
| **Kafka UI** | 8085 | HTTP | Kafka management UI | Browser |
| **Wolverine App** | 8081 | HTTP | Application API & metrics | Browser, curl |

## Important Port Distinctions

### ⚠️ Common Mistake: Kafka Ports

**WRONG** ❌
```csharp
var bootstrap = "kafka:9308";  // This is the metrics exporter, NOT Kafka!
```

**CORRECT** ✅
```csharp
var bootstrap = "kafka:9092";  // Kafka broker port for internal connections
```

### Kafka Port Breakdown

| Port | Purpose | When to Use |
|------|---------|-------------|
| **9092** | Kafka broker (internal) | From Docker containers (Wolverine app, consumers) |
| **9094** | Kafka broker (external) | From host machine (local development, testing) |
| **9308** | Kafka Exporter metrics | Only for Prometheus scraping, NOT for Kafka clients! |

## Connection Examples

### From Docker Container (e.g., Wolverine app)

```csharp
// Program.cs
var bootstrap = builder.Configuration["KAFKA:BOOTSTRAP"] ?? "kafka:9092";
```

```yaml
# docker-compose.yaml
environment:
  - KAFKA__BOOTSTRAP=kafka:9092
```

### From Host Machine (e.g., local development)

```bash
# Using kafka-console-producer
kafka-console-producer --bootstrap-server localhost:9094 --topic orders

# Using .NET app running locally
export KAFKA__BOOTSTRAP=localhost:9094
dotnet run
```

```csharp
// appsettings.Development.json
{
  "KAFKA": {
    "BOOTSTRAP": "localhost:9094"
  }
}
```

### From Prometheus (metrics scraping)

```yaml
# prometheus.yml
scrape_configs:
  - job_name: 'kafka-exporter'
    static_configs:
      - targets: ['kafka-exporter:9308']  # ← Metrics port
```

## URL Quick Reference

### Browser Access (from host machine)

```bash
# Grafana - Dashboards and monitoring
http://localhost:3000
# Login: admin / admin

# Prometheus - Metrics explorer
http://localhost:9090

# Kafka UI - Browse topics and messages
http://localhost:8085

# Wolverine App - API endpoints
http://localhost:8081
http://localhost:8081/metrics  # Prometheus metrics

# Kafka Exporter - Raw metrics
http://localhost:9308/metrics
```

### API Endpoints

```bash
# Health check
curl http://localhost:8081/

# Process an order (publish to Kafka)
curl -X POST http://localhost:8081/orders/12345678-1234-1234-1234-123456789012/process

# View application metrics
curl http://localhost:8081/metrics

# View Kafka metrics
curl http://localhost:9308/metrics
```

## Configuration Files

### docker-compose.yaml Port Mappings

```yaml
services:
  zookeeper:
    ports:
      - "2181:2181"

  kafka:
    ports:
      - "9092:9092"  # Internal broker
      - "9094:9094"  # External broker

  kafka-exporter:
    ports:
      - "9308:9308"  # Metrics only!

  prometheus:
    ports:
      - "9090:9090"

  grafana:
    ports:
      - "3000:3000"

  kafka-ui:
    ports:
      - "8085:8080"  # Note: 8080 inside, 8085 outside

  test-app:
    ports:
      - "8081:8081"
```

### Program.cs Kafka Configuration

```csharp
// CORRECT ✅
var bootstrap = builder.Configuration["KAFKA:BOOTSTRAP"] ?? "kafka:9092";

opts.UseKafka(bootstrap)
    .ConfigureClient(client => { })
    .ConfigureConsumers(consumer => { })
    .ConfigureProducers(producer => { });

opts.ListenToKafkaTopic("orders")
    .ConfigureConsumer(config =>
    {
        config.GroupId = "orders-consumer";
        config.BootstrapServers = bootstrap;  // kafka:9092
    });
```

## Troubleshooting

### Error: "Failed to resolve 'kafka:9308'"

**Problem**: Application is trying to connect to Kafka on port 9308 (metrics port)

**Solution**: Change to port 9092
```csharp
// Change this:
var bootstrap = "kafka:9308";  // ❌ WRONG

// To this:
var bootstrap = "kafka:9092";  // ✅ CORRECT
```

### Error: "Connection refused on localhost:9092"

**Problem**: Trying to connect from host machine using internal port

**Solution**: Use external port 9094
```bash
# Change this:
kafka-console-producer --bootstrap-server localhost:9092  # ❌ WRONG

# To this:
kafka-console-producer --bootstrap-server localhost:9094  # ✅ CORRECT
```

### Error: "Cannot connect to kafka:9092 from local app"

**Problem**: Running app locally (not in Docker) using internal hostname

**Solution**: Use localhost:9094 for local development
```bash
# Set environment variable
export KAFKA__BOOTSTRAP=localhost:9094

# Or in appsettings.Development.json
{
  "KAFKA": {
    "BOOTSTRAP": "localhost:9094"
  }
}
```

## Port Conflicts

If you get "port already in use" errors:

```bash
# Check what's using a port (macOS/Linux)
lsof -i :9092
lsof -i :3000

# Check what's using a port (Windows)
netstat -ano | findstr :9092

# Kill the process or change the port in docker-compose.yaml
```

## Network Architecture

```
┌─────────────────────────────────────────────────────────────┐
│ Host Machine (localhost)                                     │
│                                                              │
│  Browser ──→ :3000 (Grafana)                                │
│  Browser ──→ :9090 (Prometheus)                             │
│  Browser ──→ :8085 (Kafka UI)                               │
│  Browser ──→ :8081 (Wolverine App)                          │
│  Kafka Client ──→ :9094 (Kafka External)                    │
│                                                              │
└─────────────────────────────────────────────────────────────┘
                          │
                          │ Docker Network: observability
                          ▼
┌─────────────────────────────────────────────────────────────┐
│ Docker Containers                                            │
│                                                              │
│  ┌──────────────┐    :9092      ┌──────────────┐           │
│  │ Wolverine App│───────────────→│    Kafka     │           │
│  │   :8081      │                │ :9092, :9094 │           │
│  └──────────────┘                └──────────────┘           │
│         │                               │                    │
│         │                               │ :2181              │
│         │                         ┌─────▼──────┐            │
│         │                         │ Zookeeper  │            │
│         │                         │   :2181    │            │
│         │                         └────────────┘            │
│         │                                                    │
│         │ :9090                                              │
│         ▼                                                    │
│  ┌──────────────┐    :9308      ┌──────────────┐           │
│  │ Prometheus   │◄──────────────│Kafka Exporter│           │
│  │   :9090      │               │   :9308      │           │
│  └──────────────┘               └──────────────┘           │
│         ▲                                                    │
│         │ :9090                                              │
│         │                                                    │
│  ┌──────┴───────┐                                           │
│  │   Grafana    │                                           │
│  │    :3000     │                                           │
│  └──────────────┘                                           │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

## Summary

**Key Takeaways:**

1. **Kafka broker**: Use port **9092** from Docker containers
2. **Kafka broker**: Use port **9094** from host machine
3. **Kafka Exporter**: Port **9308** is for **metrics only**, NOT for Kafka clients!
4. **Wolverine app**: Always configure with `kafka:9092` when running in Docker
5. **Local development**: Use `localhost:9094` when running app locally

**Quick Test:**

```bash
# Start services
docker-compose up -d

# Test from host machine
curl -X POST http://localhost:8081/orders/$(uuidgen)/process

# Check logs (should NOT see port 9308 errors)
docker-compose logs test-app
```

