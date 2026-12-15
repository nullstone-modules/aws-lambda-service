locals {
  event_sources = merge(flatten([
    for mod in local.cap_modules : {
      for item in lookup(mod.outputs, "event_sources", []) : "${mod.tfId}_${item.name}" => item
    }
  ])...)
}

resource "aws_lambda_event_source_mapping" "caps" {
  for_each = local.event_sources

  function_name    = var.snapstart.enabled ? aws_lambda_alias.live[0].arn : aws_lambda_function.this.function_name
  event_source_arn = each.value.source_arn
  enabled          = try(each.value.enabled, true)

  batch_size        = try(each.value.batch_size, null)
  starting_position = try(each.value.starting_position, null)
  topics            = try(toset(jsondecode(each.value.topics)), null)

  maximum_batching_window_in_seconds = try(each.value.maximum_batching_window_in_seconds, null)
  parallelization_factor             = try(each.value.parallelization_factor, null)
  maximum_retry_attempts             = try(each.value.maximum_retry_attempts, null)
  maximum_record_age_in_seconds      = try(each.value.maximum_record_age_in_seconds, null)
  bisect_batch_on_function_error     = try(each.value.bisect_batch_on_function_error, null)
  function_response_types            = try(toset(jsondecode(each.value.function_response_types)), null)

  dynamic "destination_config" {
    for_each = compact([try(each.value.on_failure_arn, "")])

    content {
      on_failure {
        destination_arn = destination_config.value
      }
    }
  }
}
