#!/usr/bin/env bash
# ebs-cleanup.sh — 查找并安全移除孤儿 EBS 卷及超过 90 天的快照
# 用法: ./ebs-cleanup.sh [--execute]

DRY_RUN=true
[[ "$1" == "--execute" ]] && DRY_RUN=false

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
# 🛠️ 适配 Ubuntu GNU/Linux 的日期语法
CUTOFF=$(date -u -d "90 days ago" '+%Y-%m-%dT%H:%M:%S')

echo "=========================================================="
echo "=== AWS EBS Storage Audit & Cleanup (Dry-Run = $DRY_RUN) ==="
echo "=========================================================="
echo "Account ID:  $ACCOUNT_ID"
echo "Cutoff Date: $CUTOFF (Older than 90 days)"
echo ""

# ---------------------------------------------------------
# 1. 审计未挂载的孤儿卷 (Available Volumes)
# ---------------------------------------------------------
echo "▶ 1. Scanning for Unattached (Available) EBS Volumes..."
TOTAL_VOL_SIZE=0
VOL_COUNT=0

# 获取所有状态为 available 的卷信息
while IFS=$'\t' read -r VOL_ID SIZE TYPE; do
  if [ -n "$VOL_ID" ]; then
    echo "  [FOUND] Orphaned Volume: $VOL_ID | Size: ${SIZE}GB | Type: $TYPE"
    TOTAL_VOL_SIZE=$((TOTAL_VOL_SIZE + SIZE))
    VOL_COUNT=$((VOL_COUNT + 1))
    
    if [[ "$DRY_RUN" == "false" ]]; then
      echo "  -> [ACTION] Deleting volume $VOL_ID..."
      aws ec2 delete-volume --volume-id "$VOL_ID"
    else
      echo "  -> [DRY-RUN] Would delete volume $VOL_ID"
    fi
  fi
done < <(aws ec2 describe-volumes \
  --filters "Name=status,Values=available" \
  --query 'Volumes[].[VolumeId,Size,VolumeType]' \
  --output text)

# ---------------------------------------------------------
# 2. 审计历史快照 (Snapshots Older Than 90 Days)
# ---------------------------------------------------------
echo ""
echo "▶ 2. Scanning for Historic Snapshots (> 90 days)..."
TOTAL_SNAP_SIZE=0
SNAP_COUNT=0

while IFS=$'\t' read -r SNAP_ID VOL_ID SIZE START_TIME; do
  if [ -n "$SNAP_ID" ]; then
    # 检查该快照原本对应的源卷是否还存在
    VOL_EXISTS=$(aws ec2 describe-volumes --volume-ids "$VOL_ID" --query 'Volumes[0].VolumeId' --output text 2>/dev/null)
    
    if [[ "$VOL_EXISTS" == "None" || -z "$VOL_EXISTS" ]]; then
      ORPHAN_STATUS="Orphaned (Source Vol Deleted)"
    else
      ORPHAN_STATUS="Attached to active Vol"
    fi

    echo "  [FOUND] Snapshot: $SNAP_ID | Size: ${SIZE}GB | Created: $START_TIME | Status: $ORPHAN_STATUS"
    TOTAL_SNAP_SIZE=$((TOTAL_SNAP_SIZE + SIZE))
    SNAP_COUNT=$((SNAP_COUNT + 1))

    if [[ "$DRY_RUN" == "false" ]]; then
      echo "  -> [ACTION] Deleting snapshot $SNAP_ID..."
      aws ec2 delete-snapshot --snapshot-id "$SNAP_ID"
    else
      echo "  -> [DRY-RUN] Would delete snapshot $SNAP_ID"
    fi
  fi
done < <(aws ec2 describe-snapshots \
  --owner-ids "$ACCOUNT_ID" \
  --query "Snapshots[?StartTime<='${CUTOFF}'].[SnapshotId,VolumeId,VolumeSize,StartTime]" \
  --output text)

# ---------------------------------------------------------
# 3. FinOps 浪费开销精算汇总
# ---------------------------------------------------------
echo ""
echo "=========================================================="
echo "===                   AUDIT SUMMARY                    ==="
echo "=========================================================="
echo "Orphaned Volumes Found:   $VOL_COUNT (Total: ${TOTAL_VOL_SIZE} GB)"
echo "Old Snapshots Found:      $SNAP_COUNT (Total: ${TOTAL_SNAP_SIZE} GB)"

# 估算每月浪费金额 (以法兰克福 gp3 $0.08/GB-mo 和 快照 $0.05/GB-mo 为标准)
VOL_WASTE=$(echo "$TOTAL_VOL_SIZE * 0.08" | bc -l 2>/dev/null || echo "0")
SNAP_WASTE=$(echo "$TOTAL_SNAP_SIZE * 0.05" | bc -l 2>/dev/null || echo "0")
TOTAL_WASTE=$(echo "$VOL_WASTE + $SNAP_WASTE" | bc -l 2>/dev/null || echo "0")

printf "Estimated Monthly Volume Waste:   $%0.2f\n" "$VOL_WASTE"
printf "Estimated Monthly Snapshot Waste: $%0.2f\n" "$SNAP_WASTE"
printf "👉 TOTAL MONTHLY STORAGE WASTE:   $%0.2f\n" "$TOTAL_WASTE"
echo "=========================================================="

if [[ "$DRY_RUN" == "true" ]]; then
  echo "💡 Notice: This was a safe DRY-RUN. To execute actual deletion, run: ./ebs-cleanup.sh --execute"
fi
