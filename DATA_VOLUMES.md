# Data Volumes and Persistence

This document explains the persistent data volumes used by the Docker containers.

## Volume Structure

All persistent data is stored in the `./data/` directory relative to the docker-compose.yaml file:

```
WolverineProject/
├── docker-compose.yaml
└── data/                          # Created automatically on first run
    ├── zookeeper/
    │   ├── data/                  # Zookeeper data files
    │   └── logs/                  # Zookeeper transaction logs
    ├── kafka/                     # Kafka topic data and logs
    ├── prometheus/                # Prometheus time-series database
    └── grafana/                   # Grafana dashboards, users, settings
```

## What Gets Persisted

### Zookeeper (`./data/zookeeper/`)
- **data/**: Zookeeper snapshots and cluster metadata
- **logs/**: Transaction logs for data recovery
- **Why**: Preserves Kafka cluster coordination state across restarts

### Kafka (`./data/kafka/`)
- **Topic data**: All messages in Kafka topics
- **Consumer offsets**: Track which messages have been consumed
- **Topic configurations**: Partition assignments, replication settings
- **Why**: Prevents message loss when containers restart

### Prometheus (`./data/prometheus/`)
- **Time-series data**: All collected metrics
- **Retention**: Default 15 days (configurable)
- **Why**: Maintains historical metrics for analysis and dashboards

### Grafana (`./data/grafana/`)
- **Dashboards**: Custom and provisioned dashboards
- **Users**: User accounts and permissions
- **Data sources**: Connection configurations
- **Plugins**: Installed Grafana plugins
- **Why**: Preserves dashboard customizations and user settings

## Directory Creation

The `./data/` directory and subdirectories are created automatically when you first run:

```bash
docker-compose up -d
```

Docker will create the directories with appropriate permissions.

## Data Management

### Backup Data

To backup all persistent data:

```bash
# Create a backup
tar -czf wolverine-backup-$(date +%Y%m%d).tar.gz data/

# Or backup specific services
tar -czf kafka-backup-$(date +%Y%m%d).tar.gz data/kafka/
tar -czf grafana-backup-$(date +%Y%m%d).tar.gz data/grafana/
```

### Restore Data

To restore from a backup:

```bash
# Stop containers
docker-compose down

# Restore data
tar -xzf wolverine-backup-20250107.tar.gz

# Start containers
docker-compose up -d
```

### Clear All Data

To start fresh (⚠️ **WARNING: This deletes all data**):

```bash
# Stop containers
docker-compose down

# Remove all data
rm -rf data/

# Start fresh
docker-compose up -d
```

### Clear Specific Service Data

```bash
# Stop containers
docker-compose down

# Remove specific service data
rm -rf data/kafka/        # Clear Kafka messages
rm -rf data/prometheus/   # Clear metrics history
rm -rf data/grafana/      # Clear Grafana customizations

# Restart
docker-compose up -d
```

## Disk Space Management

### Check Disk Usage

```bash
# Check total data directory size
du -sh data/

# Check each service
du -sh data/*/
```

### Expected Sizes

- **Zookeeper**: ~10-50 MB (small, mostly metadata)
- **Kafka**: Varies based on message volume and retention
  - Light usage: ~100 MB
  - Heavy usage: Can grow to GBs
- **Prometheus**: ~100 MB per day (depends on scrape frequency)
  - Default retention: 15 days
  - Typical size: 1-2 GB
- **Grafana**: ~10-50 MB (dashboards and settings)

### Kafka Data Retention

Kafka data grows over time. Configure retention in docker-compose.yaml:

```yaml
environment:
  # Retain messages for 7 days
  KAFKA_LOG_RETENTION_HOURS: 168
  
  # Or limit by size (1GB per partition)
  KAFKA_LOG_RETENTION_BYTES: 1073741824
```

### Prometheus Data Retention

Configure Prometheus retention in docker-compose.yaml:

```yaml
command:
  - "--config.file=/etc/prometheus/prometheus.yml"
  - "--storage.tsdb.path=/prometheus"
  - "--storage.tsdb.retention.time=30d"  # Keep 30 days
  - "--storage.tsdb.retention.size=10GB"  # Or limit by size
```

## Permissions

### Linux/macOS

The data directories are created with the permissions of the Docker daemon. If you encounter permission issues:

```bash
# Fix permissions (run as needed)
sudo chown -R $USER:$USER data/
```

### Windows

Docker Desktop handles permissions automatically. No action needed.

## Migration

### Moving to a Different Machine

1. **Backup on old machine:**
   ```bash
   docker-compose down
   tar -czf wolverine-data.tar.gz data/
   ```

2. **Transfer the backup:**
   ```bash
   scp wolverine-data.tar.gz user@newmachine:/path/to/project/
   ```

3. **Restore on new machine:**
   ```bash
   cd /path/to/project
   tar -xzf wolverine-data.tar.gz
   docker-compose up -d
   ```

## Troubleshooting

### "Permission Denied" Errors

```bash
# Linux/macOS: Fix ownership
sudo chown -R $USER:$USER data/

# Or run with sudo (not recommended)
sudo docker-compose up -d
```

### Corrupted Data

If a service won't start due to corrupted data:

```bash
# Stop everything
docker-compose down

# Remove corrupted service data
rm -rf data/kafka/  # or whichever service is affected

# Restart
docker-compose up -d
```

### Disk Full

```bash
# Check disk space
df -h

# Clear old Prometheus data
rm -rf data/prometheus/*

# Clear old Kafka logs
rm -rf data/kafka/*

# Restart services
docker-compose restart
```

## Best Practices

1. **Regular Backups**: Backup `data/` directory regularly
2. **Monitor Disk Space**: Set up alerts when disk usage is high
3. **Configure Retention**: Set appropriate retention policies
4. **Version Control**: Never commit `data/` to git (already in .gitignore)
5. **Test Restores**: Periodically test backup restoration
6. **Separate Volumes**: For production, consider using Docker named volumes or external storage

## Production Considerations

For production environments, consider:

1. **External Storage**: Use cloud storage (AWS EBS, Azure Disks, etc.)
2. **Named Volumes**: Use Docker named volumes instead of bind mounts
3. **Backup Automation**: Set up automated backup schedules
4. **Monitoring**: Monitor disk usage and set alerts
5. **Replication**: Use Kafka replication factor > 1
6. **High Availability**: Run multiple instances with shared storage

## Example: Using Named Volumes (Production)

For production, you might prefer named volumes:

```yaml
volumes:
  zookeeper_data:
  kafka_data:
  prometheus_data:
  grafana_data:

services:
  zookeeper:
    volumes:
      - zookeeper_data:/var/lib/zookeeper/data
  
  kafka:
    volumes:
      - kafka_data:/var/lib/kafka/data
  
  prometheus:
    volumes:
      - prometheus_data:/prometheus
  
  grafana:
    volumes:
      - grafana_data:/var/lib/grafana
```

This keeps data in Docker-managed volumes instead of local directories.

