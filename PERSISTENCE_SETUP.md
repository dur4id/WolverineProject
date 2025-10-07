# Data Persistence Configuration Summary

## ✅ What Was Added

All Docker containers now have persistent data volumes configured in the same location as docker-compose.yaml.

### Volume Mappings

| Service | Container Path | Host Path | Purpose |
|---------|---------------|-----------|---------|
| **Zookeeper** | `/var/lib/zookeeper/data` | `./data/zookeeper/data` | Cluster metadata and snapshots |
| **Zookeeper** | `/var/lib/zookeeper/log` | `./data/zookeeper/logs` | Transaction logs |
| **Kafka** | `/var/lib/kafka/data` | `./data/kafka` | Topic data, messages, offsets |
| **Prometheus** | `/prometheus` | `./data/prometheus` | Time-series metrics database |
| **Grafana** | `/var/lib/grafana` | `./data/grafana` | Dashboards, users, settings |

## 📁 Directory Structure

After running `docker-compose up -d`, the following structure will be created:

```
WolverineProject/
├── docker-compose.yaml
├── data/                          # ← NEW: All persistent data
│   ├── zookeeper/
│   │   ├── data/                  # Zookeeper snapshots
│   │   └── logs/                  # Transaction logs
│   ├── kafka/                     # Kafka messages and topics
│   ├── prometheus/                # Metrics time-series data
│   └── grafana/                   # Dashboards and settings
├── infra/
├── Controllers/
└── ...
```

## 🔒 Git Ignore

The `./data/` directory is automatically excluded from version control via `.gitignore`:

```gitignore
# Docker volumes - persistent data
data/
```

This prevents accidentally committing large data files or sensitive information.

## 🎯 Benefits

### 1. **Data Survives Container Restarts**
```bash
docker-compose down
docker-compose up -d
# ✅ All your Kafka messages, metrics, and dashboards are still there!
```

### 2. **Easy Backups**
```bash
# Backup everything
tar -czf backup-$(date +%Y%m%d).tar.gz data/

# Restore
tar -xzf backup-20250107.tar.gz
```

### 3. **Development Continuity**
- Kafka topics and messages persist between sessions
- Grafana dashboard customizations are saved
- Prometheus metrics history is retained
- No need to recreate test data every time

### 4. **Easy Data Management**
```bash
# Clear all data and start fresh
docker-compose down
rm -rf data/
docker-compose up -d

# Clear only Kafka messages
docker-compose down
rm -rf data/kafka/
docker-compose up -d
```

## 📊 Expected Disk Usage

| Service | Typical Size | Notes |
|---------|-------------|-------|
| Zookeeper | 10-50 MB | Small, mostly metadata |
| Kafka | 100 MB - several GB | Grows with message volume |
| Prometheus | ~100 MB/day | Default 15-day retention |
| Grafana | 10-50 MB | Dashboards and settings |

## 🚀 Quick Start

### First Time Setup

1. **Start services** (data directory created automatically):
```bash
docker-compose up -d
```

2. **Verify data directory was created**:
```bash
ls -la data/
```

3. **Send some test messages**:
```bash
./test-kafka.sh
```

4. **Stop and restart** (data persists):
```bash
docker-compose down
docker-compose up -d
```

5. **Check Kafka UI** - your messages are still there!
   - http://localhost:8085

### Backup Your Data

```bash
# Create a backup
tar -czf wolverine-backup-$(date +%Y%m%d).tar.gz data/

# List backups
ls -lh wolverine-backup-*.tar.gz
```

### Restore from Backup

```bash
# Stop containers
docker-compose down

# Restore data
tar -xzf wolverine-backup-20250107.tar.gz

# Start containers
docker-compose up -d
```

### Start Fresh

```bash
# Stop containers
docker-compose down

# Remove all data
rm -rf data/

# Start with clean slate
docker-compose up -d
```

## 🔧 Configuration Changes

### docker-compose.yaml Changes

**Zookeeper:**
```yaml
volumes:
  - ./data/zookeeper/data:/var/lib/zookeeper/data
  - ./data/zookeeper/logs:/var/lib/zookeeper/log
```

**Kafka:**
```yaml
volumes:
  - ./data/kafka:/var/lib/kafka/data
```

**Prometheus:**
```yaml
volumes:
  - ./infra/prometheus.yml:/etc/prometheus/prometheus.yml:ro
  - ./data/prometheus:/prometheus
command:
  - "--config.file=/etc/prometheus/prometheus.yml"
  - "--storage.tsdb.path=/prometheus"
```

**Grafana:**
```yaml
volumes:
  - ./infra/grafana-datasources.yml:/etc/grafana/provisioning/datasources/datasources.yml:ro
  - ./infra/grafana-dashboards.yml:/etc/grafana/provisioning/dashboards/dashboards.yml:ro
  - ./infra/wolverine-kafka-dashboard.json:/etc/grafana/provisioning/dashboards/wolverine-kafka-dashboard.json:ro
  - ./data/grafana:/var/lib/grafana
```

## 📖 Documentation

For detailed information about data management, see:
- **[DATA_VOLUMES.md](DATA_VOLUMES.md)** - Complete guide to data volumes, backup, restore, and troubleshooting

## ⚠️ Important Notes

1. **First Run**: The `./data/` directory is created automatically on first `docker-compose up`
2. **Permissions**: Docker handles permissions automatically on most systems
3. **Disk Space**: Monitor disk usage, especially for Kafka and Prometheus
4. **Backups**: Regular backups recommended for important data
5. **Git**: The `data/` directory is excluded from version control
6. **Production**: For production, consider using Docker named volumes or cloud storage

## 🧪 Testing Persistence

### Test 1: Message Persistence

```bash
# 1. Start services
docker-compose up -d

# 2. Send a message
curl -X POST http://localhost:8081/orders/test-123/process

# 3. Verify in Kafka UI
open http://localhost:8085

# 4. Stop containers
docker-compose down

# 5. Start again
docker-compose up -d

# 6. Check Kafka UI - message is still there!
open http://localhost:8085
```

### Test 2: Grafana Dashboard Persistence

```bash
# 1. Start services
docker-compose up -d

# 2. Open Grafana and customize a dashboard
open http://localhost:3000

# 3. Make changes to the dashboard

# 4. Stop containers
docker-compose down

# 5. Start again
docker-compose up -d

# 6. Open Grafana - your changes are saved!
open http://localhost:3000
```

### Test 3: Metrics History Persistence

```bash
# 1. Start services and generate some metrics
docker-compose up -d
./test-kafka.sh

# 2. Wait a few minutes for metrics to accumulate

# 3. Check Prometheus
open http://localhost:9090

# 4. Stop and restart
docker-compose down
docker-compose up -d

# 5. Check Prometheus - historical data is still there!
open http://localhost:9090
```

## ✅ Verification Checklist

After setting up, verify:

- [ ] `./data/` directory exists
- [ ] `./data/zookeeper/`, `./data/kafka/`, `./data/prometheus/`, `./data/grafana/` subdirectories exist
- [ ] Kafka messages persist after `docker-compose down` and `docker-compose up -d`
- [ ] Grafana dashboards persist after restart
- [ ] Prometheus metrics history persists after restart
- [ ] `data/` is listed in `.gitignore`

## 🎉 Summary

You now have a fully persistent Wolverine + Kafka + Grafana setup where:

✅ **All data survives container restarts**
✅ **Easy to backup and restore**
✅ **Simple data management**
✅ **Development-friendly** (no data loss between sessions)
✅ **Production-ready** (with proper backup strategy)

For more details, see [DATA_VOLUMES.md](DATA_VOLUMES.md).

