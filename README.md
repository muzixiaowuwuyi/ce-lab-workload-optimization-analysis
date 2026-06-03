# ce-lab-workload-optimization-analysis


## Project Overview
This repository contains an automated cost optimization and FinOps auditing framework for AWS non-production environments. It features a serverless execution engine to dynamically schedule EC2 instance states and a storage inspection script designed to locate and eliminate unattached, budget-draining block storage assets.

## Core Technical Implementation
1. **Serverless Execution Engine:** A Python 3.12 AWS Lambda function that queries target instances via tag-based evaluation filters (`Schedule=business-hours`). Safety is enforced at the IAM layer using strict resource tagging condition boundaries.
2. **Timezone Adaptation:** Reconfigured the EventBridge Cron expressions from standard lab templates to precisely align with Europe/Berlin (**CEST**) working hours, preventing premature instance termination during local active windows.
3. **Storage Penetration Audit:** Created an Ubuntu-compatible GNU/Linux Bash utility (`ebs-cleanup.sh`) incorporating a standard `--execute` flag pattern to prevent accidental data erasure during dry-runs.

## Key FinOps Findings
- **Compute Optimization:** Transitioning dev environments to business-hours-only schedules generates a **67% cost reduction** (potential annual savings of **$730.92**).
- **Storage Optimization:** Successfully uncovered a detached 50GB gp3 volume costing a baseline **$4.00/month** of completely unutilized spend.

## Repository Structure
- `scheduler.py`: Serverless automation script managing EC2 run states.
- `ebs-cleanup.sh`: Advanced shell script for EBS volume and snapshot lifecycle auditing.
- `optimization-report.md`: Executive financial and technical optimization readout.