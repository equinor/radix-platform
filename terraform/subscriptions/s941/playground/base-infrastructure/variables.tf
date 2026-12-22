variable "storageaccounts" {
  description = "Max 15 characters lowercase in the storageaccount name"
  type = map(object({
    name                     = string
    resource_group_name      = optional(string, "common-playground")
    location                 = optional(string, "northeurope")
    account_tier             = optional(string, "Standard")
    account_replication_type = optional(string, "LRS")
    kind                     = optional(string, "StorageV2")
    change_feed_enabled      = optional(bool, false)
    versioning_enabled       = optional(bool, false)
    backup                   = optional(bool, false)
    principal_id             = optional(string)
    private_endpoint         = optional(bool, false)
    lifecycle_policy_rules = optional(list(object({
      name                                                    = optional(string, "Lifecycle Storageaccount")
      enabled                                                 = optional(bool, true)
      blob_types                                              = optional(list(string), ["blockBlob", "appendBlob"])
      prefix_match                                            = optional(list(string))
      delete_after_days_since_creation                        = optional(number)
      delete_after_days_since_modification_greater_than       = optional(number)
      tier_to_cool_after_days_since_modification_greater_than = optional(number)
    })), [])
  }))
  default = {
    log = {
      name = "log"
      lifecycle_policy_rules = [{
        # Only diagnostic logs; SQL audit logs in sqldbauditlogs are kept by the SQL auditing retention.
        # Why it's needed: the cleanup rule there deletes blobs 7 days after their last change. With no filter it also deleted the SQL audit logs after 7 days, even with SQL auditing set to keep them for 90.
        prefix_match                                      = ["insights-logs"]
        delete_after_days_since_modification_greater_than = 7
      }]
    },
    velero = {
      name = "velero"
      lifecycle_policy_rules = [{
        delete_after_days_since_modification_greater_than = 7
      }]
    }
  }
}

variable "appregistrations" {
  description = "App registrations"
  type = map(object({
    display_name                       = string
    service_management_reference       = string
    notes                              = string
    implicit_id_token_issuance_enabled = optional(bool, false)
    app_role_assignment_required       = optional(bool, false)
    permissions = optional(map(object({
      id        = string
      scope_ids = list(string)
    })))
    app_roles = map(object({
      Displayname = string
      Membertype  = string
      Value       = string
      Description = string
    }))
    role_assignments = map(object({
      principal_object_id = string
      role_key            = string
    }))
    optional_id_token_claims = list(string)
  }))
  default = {
    webconsole = {
      display_name                 = "Radix Web Console - Playground"
      service_management_reference = "110327"
      notes                        = "Radix Web Console - Playground Clusters"
      app_role_assignment_required = true
      permissions = {
        msgraph = {
          id = "00000003-0000-0000-c000-000000000000" # msgraph
          scope_ids = [
            "c79f8feb-a9db-4090-85f9-90d820caa0eb", # Application.Read.All
            "bc024368-1153-4739-b217-4326f2e966d0", # GroupMember.Read.All
            "e1fe6dd8-ba31-4d61-89e7-88639da4683d", # User.Read
            "7427e0e9-2fba-42fe-b0c0-848c9e6a8182", # offline_access
            "37f7f235-527c-4136-accd-4a02d197296e", # openid
            "14dad69e-099b-42c9-810b-d002981feec1"  # profile
          ]
        }
        servicenow_proxy_server = {
          id = "1b4a22f1-d4a1-4b6a-81b2-fd936daf1786" # ar-radix-servicenow-proxy-server
          scope_ids = [
            "4781537a-ed53-49fd-876b-32c274831456" # Application.Read
          ]
        }
        kubernetes_aad_server = {
          id = "6dae42f8-4368-4678-94ff-3960e28e3630" # Azure Kubernetes Service AAD Server
          scope_ids = [
            "34a47c2f-cd0d-47b4-a93c-2c41130c671c" # user.read
          ]
        }
      }
      app_roles                = {}
      role_assignments         = {}
      optional_id_token_claims = ["login_hint"]
    }
    grafana = {
      display_name                 = "radix-ar-grafana-playground"
      service_management_reference = "110327"
      notes                        = "Grafana Oauth, main app for user authentication to Grafana"
      permissions = {
        msgraph = {
          id = "00000003-0000-0000-c000-000000000000" # msgraph
          scope_ids = [
            "e1fe6dd8-ba31-4d61-89e7-88639da4683d" # User.Read
          ]
        }
      }
      app_roles = {
        system-admin = {
          Displayname = "Radix Grafana System Admins"
          Membertype  = "User"
          Value       = "GrafanaAdmin"
          Description = "Grafana System Admin"
        }
        admins = {
          Displayname = "Radix Grafana Admins"
          Membertype  = "User"
          Value       = "Admin"
          Description = "Grafana App Admins"
        }
        editors = {
          Displayname = "Radix Grafana Editors"
          Membertype  = "User"
          Value       = "Editor"
          Description = "Grafana App Editors"
        }
        viewers = {
          Displayname = "Radix Grafana Viewers"
          Membertype  = "User"
          Value       = "Viewer"
          Description = "Grafana App Viewers"
        }
      }
      role_assignments = {
        radix_contributors = {
          principal_object_id = "0095272d-cb0a-4284-b1b5-86787b692627"
          role_key            = "system-admin"
        }
        radix = {
          principal_object_id = "4b8ec60e-714c-4a9d-8e0a-3e4cfb3c3d31"
          role_key            = "editors"
        }
      }
      optional_id_token_claims = []
    }
    cr_cicd = {
      display_name                       = "radix-cr-cicd-playground"
      service_management_reference       = "110327"
      notes                              = "Used by radix-buildkit-builder"
      implicit_id_token_issuance_enabled = true
      permissions                        = {}
      app_roles                          = {}
      role_assignments                   = {}
      optional_id_token_claims           = []
    }
  }
}

variable "resource_groups_common_temporary" {
  type    = string
  default = "common"
}

variable "admin-adgroup" {
  type    = string
  default = "Radix SQL server admin - playground"
}
