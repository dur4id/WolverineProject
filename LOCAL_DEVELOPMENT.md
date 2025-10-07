# Local Development Guide

This guide explains how to run the Wolverine application locally (outside Docker) while connecting to Kafka running in Docker.

## Quick Start

### 1. Start Infrastructure Services

Start Kafka, Zookeeper, Prometheus, and Grafana in Docker:

```bash
docker-compose up -d zookeeper kafka kafka-exporter prometheus grafana kafka-ui
```

### 2. Run the Application Locally

```bash
dotnet run
```

The app will automatically use `localhost:9094` to connect to Kafka (configured in `appsettings.Development.json`).

### 3. Test the Application

```bash
# Send a test message
curl -X POST http://localhost:5000/orders/$(uuidgen)/process

# Check metrics
curl http://localhost:5000/metrics
```

## Configuration

### Kafka Bootstrap Server Configuration

The application uses different Kafka bootstrap servers depending on where it's running:

| Environment | Bootstrap Server | Configuration File |
|-------------|-----------------|-------------------|
| **Local Development** | `localhost:9094` | `appsettings.Development.json` |
| **Docker Container** | `kafka:9092` | `appsettings.json` or `docker-compose.yaml` |
| **Production** | Set via environment variable | `KAFKA__BOOTSTRAP` env var |

### appsettings.Development.json

```json
{
  "KAFKA": {
    "BOOTSTRAP": "localhost:9094"
  }
}
```

This file is used when running with `dotnet run` (Development environment).

### appsettings.json

```json
{
  "KAFKA": {
    "BOOTSTRAP": "kafka:9092"
  }
}
```

This is the default configuration used in Docker containers.

### Environment Variable Override

You can override the configuration with an environment variable:

```bash
# macOS/Linux
export KAFKA__BOOTSTRAP=localhost:9094
dotnet run

# Windows PowerShell
$env:KAFKA__BOOTSTRAP="localhost:9094"
dotnet run

# Windows CMD
set KAFKA__BOOTSTRAP=localhost:9094
dotnet run
```

## Port Reference for Local Development

| Service | URL | Purpose |
|---------|-----|---------|
| **Wolverine App** | http://localhost:5000 | Your local app (default .NET port) |
| **Kafka (External)** | localhost:9094 | Kafka broker for host machine |
| **Grafana** | http://localhost:3000 | Dashboards (admin/admin) |
| **Prometheus** | http://localhost:9090 | Metrics explorer |
| **Kafka UI** | http://localhost:8085 | Browse Kafka topics |

## Common Scenarios

### Scenario 1: Run Everything in Docker

```bash
# Start all services including the app
docker-compose up -d

# Access the app
curl http://localhost:8081/orders/$(uuidgen)/process
```

**Configuration**: Uses `kafka:9092` (internal Docker network)

### Scenario 2: Run App Locally, Infrastructure in Docker (Recommended for Development)

```bash
# Start infrastructure only
docker-compose up -d zookeeper kafka kafka-exporter prometheus grafana kafka-ui

# Run app locally
dotnet run

# Access the app
curl http://localhost:5000/orders/$(uuidgen)/process
```

**Configuration**: Uses `localhost:9094` (from `appsettings.Development.json`)

### Scenario 3: Run Everything Locally

```bash
# Start local Kafka (requires Kafka installed locally)
# Not recommended - use Docker instead
```

## Troubleshooting

### Error: "Failed to resolve 'kafka:9092'"

**Problem**: Running app locally but trying to use Docker hostname

**Solution**: 
1. Check that `appsettings.Development.json` has `"BOOTSTRAP": "localhost:9094"`
2. Make sure you're running in Development environment:
   ```bash
   echo $ASPNETCORE_ENVIRONMENT  # Should be "Development" or empty
   ```

### Error: "Connection refused on localhost:9094"

**Problem**: Kafka is not running in Docker

**Solution**: Start Kafka
```bash
docker-compose up -d kafka
docker-compose ps  # Verify kafka is running
```

### Error: "No connection could be made"

**Problem**: Port 9094 is not exposed or Kafka is not ready

**Solution**: 
1. Check Kafka is running and healthy:
   ```bash
   docker-compose ps kafka
   docker-compose logs kafka
   ```

2. Verify port is exposed:
   ```bash
   docker ps --filter "name=kafka"
   # Should show: 0.0.0.0:9094->9094/tcp
   ```

3. Wait for Kafka to be ready (can take 30-60 seconds):
   ```bash
   docker-compose logs -f kafka
   # Wait for: "Kafka Server started"
   ```

### App Uses Wrong Port

**Problem**: App is using `kafka:9092` instead of `localhost:9094`

**Solution**: Check environment and configuration priority
```bash
# 1. Check environment
echo $ASPNETCORE_ENVIRONMENT

# 2. Check if environment variable is set
echo $KAFKA__BOOTSTRAP

# 3. Verify appsettings.Development.json
cat appsettings.Development.json

# 4. Run with explicit environment
ASPNETCORE_ENVIRONMENT=Development dotnet run
```

## Development Workflow

### Typical Development Session

```bash
# 1. Start infrastructure (once per day)
docker-compose up -d zookeeper kafka kafka-exporter prometheus grafana kafka-ui

# 2. Run your app locally (restart as needed)
dotnet run

# 3. Make code changes
# Edit Program.cs, Controllers, etc.

# 4. Restart app (Ctrl+C, then dotnet run)
# Or use dotnet watch for auto-restart:
dotnet watch run

# 5. Test changes
curl -X POST http://localhost:5000/orders/$(uuidgen)/process

# 6. View logs in terminal
# Logs appear in the terminal where you ran dotnet run

# 7. Monitor in Grafana
open http://localhost:3000

# 8. When done, stop infrastructure
docker-compose down
```

### Using dotnet watch (Auto-Restart on Changes)

```bash
# Start with auto-restart on file changes
dotnet watch run

# Now edit files - app will automatically restart
```

### Debugging in IDE

**Visual Studio / Rider:**
1. Set `KAFKA__BOOTSTRAP` environment variable in launch settings
2. Or ensure `appsettings.Development.json` has correct config
3. Press F5 to debug

**VS Code:**
1. Create/edit `.vscode/launch.json`:
```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": ".NET Core Launch (web)",
      "type": "coreclr",
      "request": "launch",
      "preLaunchTask": "build",
      "program": "${workspaceFolder}/bin/Debug/net9.0/WolverineProject.dll",
      "args": [],
      "cwd": "${workspaceFolder}",
      "env": {
        "ASPNETCORE_ENVIRONMENT": "Development",
        "KAFKA__BOOTSTRAP": "localhost:9094"
      },
      "sourceFileMap": {
        "/Views": "${workspaceFolder}/Views"
      }
    }
  ]
}
```

## Testing

### Unit Tests

```bash
# Run tests (if you have any)
dotnet test
```

### Integration Tests

```bash
# Start infrastructure
docker-compose up -d

# Run integration tests
dotnet test --filter Category=Integration
```

### Manual Testing

```bash
# Start infrastructure
docker-compose up -d

# Run app
dotnet run

# In another terminal, run test script
./test-kafka.sh
```

## Monitoring During Development

### View Application Logs

```bash
# Logs appear in the terminal where you ran dotnet run
# Or use dotnet watch run for better output
```

### View Kafka Messages

1. Open Kafka UI: http://localhost:8085
2. Click **Topics** → **orders**
3. Click **Messages** tab

### View Metrics

1. **Application metrics**: http://localhost:5000/metrics
2. **Prometheus**: http://localhost:9090
3. **Grafana**: http://localhost:3000

### View Kafka Consumer Lag

```bash
# Using Kafka UI
open http://localhost:8085

# Or using Prometheus
open http://localhost:9090
# Query: kafka_consumergroup_lag{consumergroup="orders-consumer"}
```

## Performance Tips

### Faster Startup

```bash
# Keep infrastructure running, only restart app
docker-compose up -d  # Once
dotnet watch run      # Restarts automatically on changes
```

### Reduce Kafka Logs

If Kafka logs are too verbose, edit `docker-compose.yaml`:

```yaml
kafka:
  environment:
    KAFKA_LOG4J_ROOT_LOGLEVEL: WARN  # Add this line
```

### Use Hot Reload

```bash
# .NET 6+ supports hot reload
dotnet watch run

# Make changes to code - app updates without full restart
```

## Clean Up

### Stop Infrastructure

```bash
# Stop but keep data
docker-compose down

# Stop and remove data
docker-compose down
rm -rf data/
```

### Clean Build Artifacts

```bash
dotnet clean
rm -rf bin/ obj/
```

### Full Reset

```bash
# Stop everything
docker-compose down

# Remove all data
rm -rf data/

# Clean build
dotnet clean

# Rebuild
dotnet build

# Start fresh
docker-compose up -d
dotnet run
```

## Best Practices

1. **Keep infrastructure running** - Start once, use all day
2. **Use `dotnet watch run`** - Auto-restart on code changes
3. **Monitor Grafana** - Keep dashboard open while developing
4. **Check Kafka UI** - Verify messages are being sent/received
5. **Use environment-specific configs** - Don't hardcode connection strings
6. **Commit appsettings.Development.json** - Team members need it too
7. **Don't commit data/** - Already in .gitignore

## Summary

**For local development:**

✅ **Infrastructure**: Run in Docker (`docker-compose up -d`)
✅ **Application**: Run locally (`dotnet run` or `dotnet watch run`)
✅ **Configuration**: Uses `localhost:9094` automatically (from `appsettings.Development.json`)
✅ **Debugging**: Full IDE debugging support
✅ **Fast iteration**: Hot reload and auto-restart

**Key files:**
- `appsettings.Development.json` - Local development config (`localhost:9094`)
- `appsettings.json` - Docker/Production config (`kafka:9092`)
- `docker-compose.yaml` - Infrastructure services

**Quick commands:**
```bash
# Start infrastructure
docker-compose up -d

# Run app with auto-restart
dotnet watch run

# Test
curl -X POST http://localhost:5000/orders/$(uuidgen)/process

# Monitor
open http://localhost:3000  # Grafana
open http://localhost:8085  # Kafka UI
```

