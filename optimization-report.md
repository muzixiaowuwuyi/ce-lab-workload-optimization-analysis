# Workload Optimization Report
 
## Executive Summary
By deploying an automated instance scheduler and storage audit tooling within the development environment, we have successfully identified and mitigated substantial resource waste. Implementing this automation across the originally planned non-production infrastructure yields a direct cloud spend reduction of **$64.91/month**, driving an overall **67%** decrease in non-production compute and storage outlays.
 
## 1. Instance Scheduling (Priority: HIGH)
 
| Instance | Type | Current Cost/mo (24x7) | Scheduled Cost/mo (CEST) | Savings/mo |
|----------|------|------------------------|--------------------------|------------|
| dev-frontend | t3.medium | $30.37 | $10.07 | $20.30 |
| dev-backend  | t3.large  | $60.74 | $20.13 | $40.61 |
| **Subtotal** |           | **$91.11** | **$30.20** | **$60.91** |
 
**Implementation Details:** - Leveraged an AWS Lambda function triggered by Amazon EventBridge cron rules.
- Fully aligned with local Europe/Berlin business hours (**08:00 AM - 07:00 PM CEST**, Monday-Friday) to eliminate approximately 76% of idle runtime over weeknights and weekends.
 
## 2. Orphaned EBS Volumes (Priority: MEDIUM)
 
| Volume ID | Size (GB) | Monthly Cost | Action |
|-----------|-----------|--------------|--------|
| vol-037c6145192e96da6 | 50 | $4.00 | Flagged via automated audit; scheduled for safe deletion post-snapshot verification |
| **Subtotal** |    | **$4.00** | |
 
## 3. Historic Snapshots (Priority: LOW)
 
| Count | Total Size (GB) | Monthly Cost | Action |
|-------|-----------------|--------------|--------|
| 0 snapshots > 90 days | 0 GB | $0.00 | No historic snapshots detected. Recommended action: Implement AWS Data Lifecycle Manager (DLM) to proactively enforce retention policies. |
 
## Prioritized Recommendations
1. **Enforce Instance Scheduling (High Impact):** Immediate $60.91/month savings with zero impact on core development velocity.
2. **Purge Orphaned EBS Volumes (Medium Impact):** Reclaim $4.00/month by eliminating detached blocks that accumulate silently outside regular EC2 tracking.
 
## Annual Projected Savings: $778.92
