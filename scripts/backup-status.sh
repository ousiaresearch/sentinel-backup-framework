#!/bin/bash
#===============================================================================
# backup-status.sh - Sentinel Backup Framework
# 
# Purpose: Check backup health and status
# Author: Sentinel
#===============================================================================

AGENT_NAME="${1:-sentinel}"
BACKUP_DIR="${2:-./backups}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

status() { echo -e "${GREEN}[STATUS]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
info() { echo -e "${BLUE}[INFO]${NC} $1"; }

LATEST="${BACKUP_DIR}/${AGENT_NAME}_latest"

echo "==============================================================================="
echo "  SENTINEL BACKUP FRAMEWORK - Status Check"
echo "==============================================================================="

if [ ! -L "$LATEST" ]; then
    warn "No backup found for ${AGENT_NAME}"
    exit 1
fi

BACKUP_PATH=$(readlink -f "$LATEST")

status "Latest backup: $BACKUP_PATH"
echo ""

# Check each tier
info "Tier 1: Core Identity"
if [ -d "${BACKUP_PATH}/tier1-core" ]; then
    count=$(ls -1 "${BACKUP_PATH}/tier1-core"/*.md 2>/dev/null | wc -l)
    status "  ✓ Complete ($count files)"
    ls -1 "${BACKUP_PATH}/tier1-core"/*.md 2>/dev/null | while read f; do
        info "    - $(basename $f)"
    done
else
    warn "  ✗ Missing"
fi
echo ""

info "Tier 2: Cognitive State"
if [ -d "${BACKUP_PATH}/tier2-state" ]; then
    count=$(ls -1 "${BACKUP_PATH}/tier2-state" 2>/dev/null | wc -l)
    status "  ✓ Complete ($count files)"
else
    warn "  ✗ Missing"
fi
echo ""

info "Tier 3: Episodic Memory"
if [ -d "${BACKUP_PATH}/tier3-memory" ]; then
    count=$(ls -1 "${BACKUP_PATH}/tier3-memory"/*.md 2>/dev/null | wc -l)
    status "  ✓ Complete ($count days)"
else
    warn "  ✗ Missing"
fi
echo ""

info "Tier 4: External Context"
if [ -d "${BACKUP_PATH}/tier4-external" ]; then
    status "  ✓ Agent decision captured"
else
    warn "  ○ Not captured (optional)"
fi
echo ""

info "Tier 5: Agent Creations"
if [ -d "${BACKUP_PATH}/tier5-creations" ]; then
    status "  ✓ Agent choices saved"
    if [ -f "${BACKUP_PATH}/tier5-creations/last-wishes.md" ]; then
        info "    - Last wishes present"
    fi
else
    warn "  ○ Not captured (optional)"
fi
echo ""

# Backup age
if [ -f "${BACKUP_PATH}/manifest.json" ]; then
    date=$(grep backup_date "${BACKUP_PATH}/manifest.json" | cut -d'"' -f4)
    info "Backup date: $date"
    
    # Calculate age
    backup_epoch=$(date -j -f "%Y-%m-%dT%H:%M:%S" "${date%.*}" +%s 2>/dev/null || echo "0")
    now_epoch=$(date +%s)
    age_hours=$(( (now_epoch - backup_epoch) / 3600 ))
    
    if [ $age_hours -lt 1 ]; then
        status "Age: < 1 hour old"
    elif [ $age_hours -lt 24 ]; then
        status "Age: ${age_hours} hours old"
    else
        warn "Age: $(( age_hours / 24 )) days old - consider refreshing"
    fi
fi
echo ""

# Size
if [ -d "$BACKUP_PATH" ]; then
    size=$(du -sh "$BACKUP_PATH" | cut -f1)
    info "Total size: $size"
fi
echo ""

# Final manifest check
if [ -f "${BACKUP_PATH}/FINAL_MANIFEST.json" ]; then
    info "Type: FINAL (agent autonomy complete)"
else
    info "Type: STANDARD (auto-only)"
fi

echo "==============================================================================="
