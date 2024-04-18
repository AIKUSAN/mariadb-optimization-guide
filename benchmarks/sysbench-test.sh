#!/bin/bash
#
# Sysbench Database Benchmark
# Tests database performance under load
#
# Usage:
#   ./sysbench-test.sh                  # Use defaults
#   ./sysbench-test.sh --threads 16     # Custom thread count
#   ./sysbench-test.sh --duration 300   # 5-minute test

set -euo pipefail

# Configuration
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-3306}"
DB_USER="${DB_USER:-root}"
DB_PASS="${DB_PASS:-}"
DB_NAME="sysbench_test"

# Test parameters
THREADS=${THREADS:-8}
DURATION=${DURATION:-60}
TABLE_SIZE=${TABLE_SIZE:-1000000}
TABLES=${TABLES:-10}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --threads)
            THREADS="$2"
            shift 2
            ;;
        --duration)
            DURATION="$2"
            shift 2
            ;;
        --table-size)
            TABLE_SIZE="$2"
            shift 2
            ;;
        *)
            echo "Unknown option: $1"
            echo "Usage: $0 [--threads N] [--duration SEC] [--table-size ROWS]"
            exit 1
            ;;
    esac
done

# Check if sysbench is installed
if ! command -v sysbench &> /dev/null; then
    echo "ERROR: sysbench is not installed"
    echo "Install with: apt-get install sysbench"
    exit 1
fi

echo "===== MariaDB Performance Benchmark ====="
echo "Host: $DB_HOST:$DB_PORT"
echo "Database: $DB_NAME"
echo "Threads: $THREADS"
echo "Duration: ${DURATION}s"
echo "Table size: $TABLE_SIZE rows"
echo "Tables: $TABLES"
echo

# Create database if it doesn't exist
mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" -e "CREATE DATABASE IF NOT EXISTS $DB_NAME;" 2>/dev/null || {
    echo "ERROR: Cannot connect to database"
    exit 1
}

# Prepare test data
echo "Preparing test data..."
sysbench oltp_read_write \
    --db-driver=mysql \
    --mysql-host="$DB_HOST" \
    --mysql-port="$DB_PORT" \
    --mysql-user="$DB_USER" \
    --mysql-password="$DB_PASS" \
    --mysql-db="$DB_NAME" \
    --tables="$TABLES" \
    --table-size="$TABLE_SIZE" \
    prepare

echo
echo "Running benchmark..."
echo

# Run the test
sysbench oltp_read_write \
    --db-driver=mysql \
    --mysql-host="$DB_HOST" \
    --mysql-port="$DB_PORT" \
    --mysql-user="$DB_USER" \
    --mysql-password="$DB_PASS" \
    --mysql-db="$DB_NAME" \
    --tables="$TABLES" \
    --table-size="$TABLE_SIZE" \
    --threads="$THREADS" \
    --time="$DURATION" \
    --report-interval=10 \
    run

echo
echo "Cleaning up..."

# Cleanup
sysbench oltp_read_write \
    --db-driver=mysql \
    --mysql-host="$DB_HOST" \
    --mysql-port="$DB_PORT" \
    --mysql-user="$DB_USER" \
    --mysql-password="$DB_PASS" \
    --mysql-db="$DB_NAME" \
    --tables="$TABLES" \
    cleanup

echo
echo "===== Benchmark Complete ====="
echo
echo "Key metrics to look for:"
echo "  - Transactions per second (TPS)"
echo "  - Query latency (95th percentile < 50ms is good)"
echo "  - Deadlocks (should be 0)"
echo
echo "Compare before/after optimization to measure improvement"
