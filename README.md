# AWS Cost Optimization: Right-Sizing a Web Server

🇫🇷 [Version française](README.fr.md)

## The problem
A café website runs on AWS. Its database has already been migrated to **Amazon RDS**, but the web server is still a `t3.small` instance with the old local MariaDB database installed on it: software that nobody uses, on a server sized for a workload it no longer carries. In this lab (AWS re/Start, lab 189), I had to **reduce the cost without breaking the website**, and prove the savings with the **AWS Pricing Calculator**.

## Result

| | Before | After | Difference |
|---|---|---|---|
| Amazon EC2 (web server) | 19.18 USD | 9.59 USD | **−50 %** |
| Amazon RDS for MariaDB | 54.86 USD | 54.86 USD | — |
| **Total per month** | **74.04 USD** | **64.45 USD** | **−9.59 USD (−13 %)** |
| Total over 12 months | 888.48 USD | 773.40 USD | **−115.08 USD** |

![Before and after](diagram.png)

## What I did
1. **Removed the unused local database** (MariaDB) from the web server
2. **Right-sized the instance** from `t3.small` to `t3.micro` with the AWS CLI
3. **Checked that the website still works** after the change
4. **Estimated the costs** before and after with the AWS Pricing Calculator

I grouped the CLI commands into a reusable script: [`rightsize-instance.sh`](scripts/rightsize-instance.sh).

## Step by step

### 1. Remove what is no longer used
The application now uses RDS, so the local MariaDB server and its 6 dependent packages were dead weight. I uninstalled them:

![MariaDB removed](captures/02-mariadb-removed.png)

### 2. Resize the instance
An instance type can only be changed while the instance is stopped. I stopped it:

![Stop the instance](captures/01-stop-instance.png)

Then changed its type to `t3.micro`, restarted it, and checked the new type:

![Resize to t3.micro](captures/03-resize-to-t3-micro.png)

### 3. Check that nothing is broken
The café website still loads normally after the change:

![Website still works](captures/04-cafe-site-still-works.png)

### 4. Prove the savings
I estimated the monthly cost of the architecture with the AWS Pricing Calculator, before (`t3.small`)…

![Cost before](captures/05-cost-before.png)

…and after (`t3.micro`):

![Cost after](captures/06-cost-after.png)

## Challenges and what I learned
- **My first estimate was wrong** (76.34 USD): I had entered 40 GB of RDS storage instead of 20 GB. A cost estimate is only as good as its inputs, so I checked each line against the real configuration before using the numbers.
- **The public IP address changes** after a stop/start. Anything pointing to the old address (a bookmark, a DNS record) breaks. In production, an **Elastic IP** or a load balancer avoids this.
- **The instance type cannot be changed while it is running**: the resize means a short downtime, so it has to be planned.

## The risk of optimizing only for cost
Cutting capacity too far can slow the application down or make it fail under a traffic peak. An outage or a breach of a service-level agreement can cost far more than the savings on the bill. Optimizing means **matching capacity to the real need**, after checking the performance requirements, not simply choosing the smallest option.

**Trade-off in this lab:** the `t3.micro` halves the EC2 cost but also halves the CPU and memory. If traffic grew strongly, this smaller instance could become a bottleneck.

## What I would do in production
- Base the decision on **CloudWatch metrics** (CPU, memory, network) over several weeks, not on a single observation
- Use **AWS Compute Optimizer** to get right-sizing recommendations
- Look at the bigger cost line: **RDS is 85 % of the bill**. Next steps would be to check its utilization and consider a **Reserved Instance** or a **Savings Plan**
- Place the web servers in an **Auto Scaling group** so capacity follows the traffic
- Set an **AWS Budgets** alert to detect cost drift

---
*Project completed as part of the AWS re/Start program. The lab instructions belong to AWS; this repository contains my own work and results.*
