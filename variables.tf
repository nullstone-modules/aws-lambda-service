variable "memory" {
  type        = number
  default     = 128
  description = <<EOF
The amount of memory to reserve and cap the service.
If the service exceeds this amount, the service will be killed with exit code 127 representing "Out-of-memory".
Memory is measured in MiB, or megabytes.
This means the default is 128 MiB or 0.125 GiB.
EOF
}

variable "timeout" {
  type        = number
  default     = 3
  description = <<EOF
The maximum number of seconds the service is allotted to execute.
The maximum this can be set is 900 seconds (15 minutes).
EOF
}

variable "reserved_concurrent_executions" {
  type        = number
  default     = 100
  nullable    = false
  description = <<EOF
The number of concurrent executions reserved for the service, which is also the most it can run at once.
Set to -1 to reserve none and share the account's unreserved concurrency. Set to 0 to stop all invocations.
AWS keeps 100 executions unreserved in each account, so the apply fails if the account cannot spare this amount.
EOF

  validation {
    condition     = var.reserved_concurrent_executions >= -1 && floor(var.reserved_concurrent_executions) == var.reserved_concurrent_executions
    error_message = "reserved_concurrent_executions must be a whole number of -1 or greater."
  }
}

variable "runtime" {
  type        = string
  description = <<EOF
The runtime of the service.
As of this publishing, the possible values supported by AWS Lambda for zip-packaged functions are:
nodejs24.x, nodejs22.x, python3.14, python3.13, python3.12, python3.11, python3.10, java25, java21, java17, java11, java8.al2, dotnet10, dotnet8, ruby4.0, ruby3.4, ruby3.3, provided.al2023, provided.al2.
https://docs.aws.amazon.com/lambda/latest/dg/lambda-runtimes.html#runtimes-supported
EOF
}

variable "handler" {
  type        = string
  description = <<EOF
The entrypoint defined in the code that AWS executes when running the lambda.
See https://docs.aws.amazon.com/lambda/latest/dg/gettingstarted-features.html#gettingstarted-features-programmingmodel for runtime-specific instructions.
EOF
}

variable "snapstart" {
  type = object({
    enabled          = optional(bool, false)
    versions_to_keep = optional(number, 3)
  })
  default     = {}
  nullable    = false
  description = <<EOF
Configures Lambda SnapStart, which reduces cold start times.
AWS initializes the function once per deploy, snapshots it, and resumes from that snapshot on a cold start.

`enabled` turns SnapStart on. AWS supports it on these runtimes only: Java 11 and later, Python 3.12 and later, and .NET 8 and later.
Deploys take longer because AWS snapshots each new version before it receives traffic.
AWS charges for each stored snapshot and for each restore.

`versions_to_keep` is the number of published versions to keep, including the one receiving traffic.
Each deploy publishes a new version and removes older ones beyond this count.
Every kept version has a stored snapshot that AWS charges for.
EOF

  validation {
    condition     = var.snapstart.versions_to_keep >= 1
    error_message = "snapstart.versions_to_keep must be at least 1."
  }
}

variable "alert_thresholds" {
  type = object({
    error_rate = optional(number, 5)
  })
  default     = {}
  description = <<EOF
Thresholds for CloudWatch alarms on the lambda function. Only active when a notification connection is provided.
- error_rate: Percentage of invocations that error over a 5-minute period to trigger the alarm (default: 5%)
EOF
}
