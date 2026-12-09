terraform {
  required_providers {
    infradots = {
      source  = "infra-dots/infradots"
      version = ">= 1.0.0"
    }
  }
}

provider "infradots" {
  token    = var.infradots_token
  hostname = var.infradots_hostname
}

locals {
  run_id = formatdate("YYYYMMDDhhmmss", timestamp())
}

# ──────────────────────────────────────────────
# VCS (with new fields)
# ──────────────────────────────────────────────

resource "infradots_vcs" "test_vcs" {
  organization_name = var.organization_name
  name              = "test-vcs-integration-${local.run_id}"
  vcs_type          = "github"
  url               = "https://github.com"
  client_id         = "test-client-id"
  client_secret     = "test-client-secret"
  description       = "Test VCS connection for integration tests"
  connection_type   = "OAUTH"
}

# ──────────────────────────────────────────────
# Workspace (with new fields)
# ──────────────────────────────────────────────

resource "infradots_workspace" "test_workspace" {
  organization_name = var.organization_name
  name              = "test-ws-${local.run_id}"
  description       = "Test workspace for integration tests"
  source            = "https://github.com/example/terraform-config"
  branch            = "main"
  terraform_version = "1.5.0"

  auto_apply         = false
  iac_type           = "TF"
  default_job_action = "plan"
  folder             = "/"
  execution_mode     = "Remote"
  agents_enabled     = false
  tags = {
    environment = "integration-test"
    managed_by  = "tofu"
  }

  drift_detection_enabled = false
  remedy_drift            = false
  auto_implement_changes  = false
}

resource "infradots_workspace" "test_workspace_b" {
  organization_name = var.organization_name
  name              = "test-ws-b-${local.run_id}"
  description       = "Second workspace for interconnection tests"
  source            = "https://github.com/example/terraform-config"
  branch            = "main"
  terraform_version = "1.5.0"
  execution_mode    = "Remote"
  agent_pool_id     = infradots_worker_pool.test_agent_pool.id
}

# ──────────────────────────────────────────────
# Variable
# ──────────────────────────────────────────────

resource "infradots_variable" "test_workspace_variable" {
  organization_name = var.organization_name
  workspace         = infradots_workspace.test_workspace.name
  key               = "test_ws_var_${local.run_id}"
  value             = "test-workspace-value"
  description       = "Test workspace variable for integration tests"
  category          = "terraform"
  sensitive         = false
  hcl               = false
}

data "infradots_variable_data" "lookup_variable" {
  organization_name = var.organization_name
  workspace_name    = infradots_workspace.test_workspace.name
  key               = infradots_variable.test_workspace_variable.key

  depends_on = [infradots_variable.test_workspace_variable]
}

# ──────────────────────────────────────────────
# Team
# ──────────────────────────────────────────────

resource "infradots_team" "test_team" {
  organization_name = var.organization_name
  name              = "test-team-${local.run_id}"
}

data "infradots_team_data" "lookup_team" {
  organization_name = var.organization_name
  name              = infradots_team.test_team.name

  depends_on = [infradots_team.test_team]
}

# ──────────────────────────────────────────────
# Permission (org-level, assigned to team)
# ──────────────────────────────────────────────

resource "infradots_permission" "team_read_workspaces" {
  organization_name = var.organization_name
  team_id           = infradots_team.test_team.id
  permission        = "read_workspaces"
}

resource "infradots_permission" "team_write_workspaces" {
  organization_name = var.organization_name
  team_id           = infradots_team.test_team.id
  permission        = "write_workspaces"
}

# ──────────────────────────────────────────────
# Worker Pool
# ──────────────────────────────────────────────

resource "infradots_worker_pool" "test_pool" {
  organization_name    = var.organization_name
  name                 = "test-pool-${local.run_id}"
  restrict_to_assigned = false
}

data "infradots_worker_pool_data" "lookup_pool" {
  organization_name = var.organization_name
  name              = infradots_worker_pool.test_pool.name

  depends_on = [infradots_worker_pool.test_pool]
}

# An agent pool: assigned to a workspace, and as the organization's default.
resource "infradots_worker_pool" "test_agent_pool" {
  organization_name = var.organization_name
  name              = "test-agent-pool-${local.run_id}"
  kind              = "agent"
}

data "infradots_worker_pool_data" "lookup_agent_pool" {
  organization_name = var.organization_name
  name              = infradots_worker_pool.test_agent_pool.name

  depends_on = [infradots_worker_pool.test_agent_pool]
}

resource "infradots_organization_agent_pool" "test_org_agent_pool" {
  organization_name = var.organization_name
  agent_pool_id     = infradots_worker_pool.test_agent_pool.id
}

data "infradots_workspace_data" "lookup_workspace_b" {
  organization_name = var.organization_name
  name              = infradots_workspace.test_workspace_b.name

  depends_on = [infradots_workspace.test_workspace_b]
}

# ──────────────────────────────────────────────
# Workspace Interconnection
# ──────────────────────────────────────────────

resource "infradots_workspace_interconnection" "test_interconnection" {
  organization_name = var.organization_name
  workspace_name    = infradots_workspace.test_workspace.name
  connected_to      = [infradots_workspace.test_workspace_b.name]
  condition         = "full_apply"
}

data "infradots_workspace_interconnection_data" "lookup_interconnection" {
  organization_name = var.organization_name
  workspace_name    = infradots_workspace.test_workspace.name

  depends_on = [infradots_workspace_interconnection.test_interconnection]
}

# ──────────────────────────────────────────────
# Integration
# ──────────────────────────────────────────────

resource "infradots_integration" "test_integration" {
  organization_name = var.organization_name
  name              = "test-integration-${local.run_id}"
  type              = "WEBHOOK"
  api_url           = "https://example.com/webhook"
  description       = "Test integration for integration tests"
}

data "infradots_integration_data" "lookup_integration" {
  organization_name = var.organization_name
  name              = infradots_integration.test_integration.name

  depends_on = [infradots_integration.test_integration]
}

# ──────────────────────────────────────────────
# Workspace Integration
# ──────────────────────────────────────────────

resource "infradots_workspace_integration" "test_ws_integration" {
  organization_name = var.organization_name
  workspace_name    = infradots_workspace.test_workspace.name
  integration_id    = infradots_integration.test_integration.id
  run_after_stage   = "apply"
}

# ──────────────────────────────────────────────
# Workspace Schedule
# ──────────────────────────────────────────────

resource "infradots_workspace_schedule" "test_schedule" {
  organization_name = var.organization_name
  workspace_name    = infradots_workspace.test_workspace.name
  type              = "plan"
  crontab           = "0 9 * * 1"
}

data "infradots_workspace_schedule_data" "lookup_schedule" {
  organization_name = var.organization_name
  workspace_name    = infradots_workspace.test_workspace.name
  type              = infradots_workspace_schedule.test_schedule.type

  depends_on = [infradots_workspace_schedule.test_schedule]
}

# ──────────────────────────────────────────────
# Agent Skill
# ──────────────────────────────────────────────

resource "infradots_agent_skill" "test_skill" {
  organization_name = var.organization_name
  name              = "test-skill-${local.run_id}"
  display_name      = "Test Skill"
  description       = "Integration test skill"
  instructions      = "When reviewing Terraform changes, require a description on every variable block and flag any resource missing the standard env and owner tags."
  enabled           = true
  config            = jsonencode({ model = "claude-sonnet-4-6", temperature = 0.5 })
}

# ──────────────────────────────────────────────
# Outputs
# ──────────────────────────────────────────────

output "team_id" {
  value = infradots_team.test_team.id
}

output "team_name_from_data" {
  value = data.infradots_team_data.lookup_team.name
}

output "worker_pool_id" {
  value = infradots_worker_pool.test_pool.id
}

output "worker_pool_workers_count" {
  value = data.infradots_worker_pool_data.lookup_pool.workers_count
}

output "workspace_tags" {
  value = infradots_workspace.test_workspace.tags
}

output "workspace_interconnection_id" {
  value = infradots_workspace_interconnection.test_interconnection.id
}

output "integration_id" {
  value = infradots_integration.test_integration.id
}

output "integration_type_from_data" {
  value = data.infradots_integration_data.lookup_integration.type
}

output "workspace_schedule_id" {
  value = infradots_workspace_schedule.test_schedule.id
}

output "workspace_schedule_from_data" {
  value = data.infradots_workspace_schedule_data.lookup_schedule.schedule
}

output "variable_key_from_data" {
  value = data.infradots_variable_data.lookup_variable.key
}

output "agent_skill_id" {
  value = infradots_agent_skill.test_skill.id
}

output "agent_skill_is_github_sourced" {
  value = infradots_agent_skill.test_skill.is_github_sourced
}

output "pool_kinds_from_data" {
  value = {
    executor = data.infradots_worker_pool_data.lookup_pool.kind
    agent    = data.infradots_worker_pool_data.lookup_agent_pool.kind
  }
}

output "workspace_b_agent_pool_matches" {
  value = data.infradots_workspace_data.lookup_workspace_b.agent_pool_id == infradots_worker_pool.test_agent_pool.id
}

output "org_agent_pool_id" {
  value = infradots_organization_agent_pool.test_org_agent_pool.agent_pool_id
}
