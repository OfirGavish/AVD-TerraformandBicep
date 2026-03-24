# Host Pool Module - Variables
variable "resource_group_name" {
  description = "Resource group name"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "workload_name" {
  description = "Workload name"
  type        = string
}

variable "host_pool_type" {
  description = "Host pool type"
  type        = string
}

variable "max_session_limit" {
  description = "Maximum session limit"
  type        = number
}

variable "load_balancer_type" {
  description = "Load balancer type"
  type        = string
}

variable "friendly_name" {
  description = "Friendly name"
  type        = string
}

variable "validation_environment" {
  description = "Validation environment flag"
  type        = bool
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID"
  type        = string
  default     = null
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
}
