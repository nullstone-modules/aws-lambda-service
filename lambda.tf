locals {
  // With SnapStart, triggers invoke the function through this alias instead of $LATEST
  live_alias_name    = "live"
  function_qualifier = var.snapstart.enabled ? local.live_alias_name : null

  // AWS only supports SnapStart on these managed runtimes for zip-packaged functions
  snapstart_runtime_supported = can(regex("^(java(1[1-9]|[2-9][0-9])|python3\\.(1[2-9]|[2-9][0-9])|dotnet([89]|[1-9][0-9]))$", var.runtime))
}

resource "aws_lambda_alias" "live" {
  count = var.snapstart.enabled ? 1 : 0

  name             = local.live_alias_name
  function_name    = aws_lambda_function.this.function_name
  function_version = aws_lambda_function.this.version
}

resource "aws_lambda_function" "this" {
  #bridgecrew:skip=CKV_AWS_272: "Ensure AWS Lambda function is configured to validate code-signing". Nullstone users are responsible for code-signing.
  function_name                  = local.resource_name
  handler                        = var.handler
  role                           = module.scaffold.executor.arn
  runtime                        = var.runtime
  memory_size                    = var.memory
  timeout                        = var.timeout
  tags                           = local.tags
  s3_bucket                      = aws_s3_bucket.artifacts.bucket
  s3_key                         = local.has_artifact ? local.artifact_key : aws_s3_object.placeholder.key
  reserved_concurrent_executions = var.reserved_concurrent_executions
  kms_key_arn                    = module.scaffold.kms_key.arn
  publish                        = var.snapstart.enabled

  dynamic "snap_start" {
    for_each = var.snapstart.enabled ? [1] : []

    content {
      apply_on = "PublishedVersions"
    }
  }

  vpc_config {
    security_group_ids = [aws_security_group.this.id]
    subnet_ids         = local.private_subnet_ids
  }

  environment {
    variables = local.all_env_vars
  }

  tracing_config {
    mode = "Active"
  }

  dynamic "dead_letter_config" {
    for_each = local.dead_letter_queues

    content {
      target_arn = dead_letter_config.value.queue_arn
    }
  }

  lifecycle {
    precondition {
      condition     = !var.snapstart.enabled || local.snapstart_runtime_supported
      error_message = "SnapStart is not supported on the \"${var.runtime}\" runtime. AWS supports SnapStart on Java 11 and later (java11, java17, ...), Python 3.12 and later (python3.12, ...), and .NET 8 and later (dotnet8, ...). Change the runtime or set snapstart.enabled to false."
    }
  }
}
