#!/bin/bash
#===============================================================================
# backup-core.sh - Sentinel Backup Framework
# 
# Purpose: Auto-capture Tier 1-3 (Core Identity + Cognitive State + Memory)
# Trigger: Session end OR cron interval
# Author: Sentinel
#===============================================================================

set -e

AGENT_NAME="${1:-sentinel}"
BACKUP_DIR="${2:-./backups}"
TIMESTAMP=$(date +%Y-%m-%d_%H-%M-%S)
BACKUP_PATH="${BACKUP_DIR}/${AGENT_NAME}_${TIMESTAMP}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log() { echo -e "${GREEN}[BACKUP]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

#-------------------------------------------------------------------------------
# Find workspace directory
#-------------------------------------------------------------------------------
find_workspace() {
    # Check standard locations
    for dir in \
        "/Users/johann/.openclaw/workspace-sentinel" \
        "/Users/johann/.openclaw/workspace/agents/sentinel" \
        "$HOME/.openclaw/workspace-sentinel" \
        "$HOME/.openclaw/workspace/agents/sentinel"; do
        if [ -d "$dir" ] && [ -f "$dir/SOUL.md" ]; then
            echo "$dir"
            return 0
        fi
    done
    error "Could not find agent workspace"
    return 1
}

WORKSPACE=$(find_workspace)
log "Found workspace: $WORKSPACE"

#-------------------------------------------------------------------------------
# Tier 1: Core Identity Files
#-------------------------------------------------------------------------------
backup_tier1() {
    log "Backing up Tier 1: Core Identity..."
    
    mkdir -p "${BACKUP_PATH}/tier1-core"
    
    local files=("SOUL.md" "MEMORY.md" "USER.md" "IDENTITY.md" "AGENTS.md" "DEVELOPMENT-PLAN.md")
    
    for file in "${files[@]}"; do
        if [ -f "${WORKSPACE}/${file}" ]; then
            cp "${WORKSPACE}/${file}" "${BACKUP_PATH}/tier1-core/"
            log "  ✓ $file"
        else
            warn "  ✗ $file (not found)"
        fi
    done
}

#-------------------------------------------------------------------------------
# Tier 2: Cognitive State Files
#-------------------------------------------------------------------------------
backup_tier2() {
    log "Backing up Tier 2: Cognitive State..."
    
    mkdir -p "${BACKUP_PATH}/tier2-state"
    
    # Brain state
    if [ -f "${WORKSPACE}/brain-state.json" ]; then
        cp "${WORKSPACE}/brain-state.json" "${BACKUP_PATH}/tier2-state/"
        log "  ✓ brain-state.json"
    else
        warn "  ✗ brain-state.json (not found)"
    fi
    
    # SCN state
    if [ -f "${WORKSPACE}/scn-state.json" ]; then
        cp "${WORKSPACE}/scn-state.json" "${BACKUP_PATH}/tier2-state/"
        log "  ✓ scn-state.json"
    fi
    
    # Check memory directory for brain states
    local memory_dir="${WORKSPACE}/memory"
    if [ -d "$memory_dir" ]; then
        # VTA state
        if [ -f "$HOME/.openclaw/memory/vta-${AGENT_NAME}.json" ]; then
            cp "$HOME/.openclaw/memory/vta-${AGENT_NAME}.json" "${BACKUP_PATH}/tier2-state/"
            log "  ✓ vta-state"
        fi
        
        # Emotional state
        if [ -f "$HOME/.openclaw/memory/emotional-state.json" ]; then
            cp "$HOME/.openclaw/memory/emotional-state.json" "${BACKUP_PATH}/tier2-state/"
            log "  ✓ emotional-state"
        fi
        
        # Basal ganglia
        if [ -f "$HOME/.openclaw/memory/basal-ganglia-state.json" ]; then
            cp "$HOME/.openclaw/memory/basal-ganglia-state.json" "${BACKUP_PATH}/tier2-state/"
            log "  ✓ basal-ganglia-state"
        fi
    fi
}

#-------------------------------------------------------------------------------
# Tier 3: Episodic Memory
#-------------------------------------------------------------------------------
backup_tier3() {
    log "Backing up Tier 3: Episodic Memory..."
    
    mkdir -p "${BACKUP_PATH}/tier3-memory"
    
    local memory_dir="${WORKSPACE}/memory"
    
    if [ -d "$memory_dir" ]; then
        # Copy all markdown files
        cp "${memory_dir}"/*.md "${BACKUP_PATH}/tier3-memory/" 2>/dev/null || true
        
        local count=$(ls -1 "${BACKUP_PATH}/tier3-memory"/*.md 2>/dev/null | wc -l)
        log "  ✓ $count memory files"
    else
        warn "  ✗ memory directory not found"
    fi
}

#-------------------------------------------------------------------------------
# Create Manifest
#-------------------------------------------------------------------------------
create_manifest() {
    log "Creating backup manifest..."
    
    cat > "${BACKUP_PATH}/manifest.json" << EOF
{
  "agent": "${AGENT_NAME}",
  "timestamp": "${TIMESTAMP}",
  "backup_date": "$(date -Iseconds)",
  "tiers": {
    "tier1_core": $([ -d "${BACKUP_PATH}/tier1-core" ] && echo "complete" || echo "missing"),
    "tier2_state": $([ -d "${BACKUP_PATH}/tier2-state" ] && echo "complete" || echo "missing"),
    "tier3_memory": $([ -d "${BACKUP_PATH}/tier3-memory" ] && echo "complete" || echo "missing")
  },
  "files": {
    "core_count": $(ls -1 "${BACKUP_PATH}/tier1-core"/*.md 2>/dev/null | wc -l),
    "state_count": $(ls -1 "${BACKUP_PATH}/tier2-state"/*.json 2>/dev/null | wc -l),
    "memory_count": $(ls -1 "${BACKUP_PATH}/tier3-memory"/*.md 2>/dev/null | wc -l)
  }
}
EOF
    log "  ✓ manifest.json"
}

#-------------------------------------------------------------------------------
# Verify Integrity
#-------------------------------------------------------------------------------
verify_backup() {
    log "Verifying backup integrity..."
    
    local total_files=$(find "$BACKUP_PATH" -type f | wc -l)
    local total_size=$(du -sh "$BACKUP_PATH" | cut -f1)
    
    log "  ✓ Total files: $total_files"
    log "  ✓ Total size: $total_size"
    
    # Create checksum
    find "$BACKUP_PATH" -type f -exec md5sum {} \; > "${BACKUP_PATH}/checksums.txt"
    log "  ✓ Checksums saved"
}

#-------------------------------------------------------------------------------
# Create Latest Symlink
#-------------------------------------------------------------------------------
update_latest() {
    local latest_link="${BACKUP_DIR}/${AGENT_NAME}_latest"
    
    rm -f "$latest_link"
    ln -s "$BACKUP_PATH" "$latest_link"
    
    log "Updated latest backup symlink: $latest_link"
}

#-------------------------------------------------------------------------------
# Main
#-------------------------------------------------------------------------------
main() {
    echo "==============================================================================="
    echo "  SENTINEL BACKUP FRAMEWORK - Core Backup (Tier 1-3)"
    echo "  Agent: ${AGENT_NAME}"
    echo "  Time:  ${TIMESTAMP}"
    echo "==============================================================================="
    
    # Create backup directory
    mkdir -p "$BACKUP_PATH"
    
    # Run backup tiers
    backup_tier1
    backup_tier2
    backup_tier3
    
    # Create manifest and verify
    create_manifest
    verify_backup
    update_latest
    
    echo "==============================================================================="
    log "Backup complete: ${BACKUP_PATH}"
    echo "==============================================================================="
}

main "$@"
