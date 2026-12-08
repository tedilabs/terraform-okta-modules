variable "name" {
  description = "(Required) The label of the Okta OIDC application. The application's display name."
  type        = string
  nullable    = false
}

variable "type" {
  description = "(Required) The type of client application. Valid values are `browser`, `native`, `service`, `web`."
  type        = string
  nullable    = false

  validation {
    condition     = contains(["browser", "native", "service", "web"], var.type)
    error_message = "Valid value for `type` is `browser`, `native`, `service`, or `web`."
  }
}

variable "logo_path" {
  description = "(Optional) A local file path to the logo. The file must be in PNG, JPG, or GIF format, and less than 1 MB in size."
  type        = string
  default     = null
  nullable    = true
}

variable "enabled" {
  description = "(Optional) Whether to enable the Okta OIDC application. Defaults to `true`."
  type        = bool
  default     = true
  nullable    = false
}

variable "profile_mapping" {
  description = <<EOF
  (Optional) A profile mapping from the default Okta user profile to this application's user profile. Defaults to `{}` (unmanaged). Existing attributes omitted from `attributes` are preserved unless `exclusive_attribute_management_enabled` is `true`. Token claim inclusion depends on the authorization server, scopes, and claim configuration. Destroying this resource (including clearing previously configured attributes) removes all non-login mappings, even unmanaged ones, regardless of `exclusive_attribute_management_enabled`. `profile_mapping` block as defined below.
    (Optional) `exclusive_attribute_management_enabled` - Whether to remove attribute mappings that are not explicitly configured. Only applies when `attributes` is nonempty. Defaults to `false`.
    (Optional) `always_apply` - Whether to reapply the mappings to existing users after an update. Defaults to `false`. This uses a private Okta API and is ignored with OAuth 2.0 authentication.
    (Optional) `attributes` - A map of target app profile attributes to mapping configurations. Defaults to `{}`; an empty map leaves the profile mapping unmanaged. Target attributes must already exist in the app profile schema.
      (Required) `expression` - The Okta Expression Language expression for the attribute.
      (Optional) `apply_on` - When to apply the mapping. `CREATE_AND_UPDATE` applies on user creation and update; `CREATE` applies only on creation. Defaults to `CREATE_AND_UPDATE`.
  EOF
  type = object({
    exclusive_attribute_management_enabled = optional(bool, false)
    always_apply                           = optional(bool, false)
    attributes = optional(map(object({
      expression = string
      apply_on   = optional(string, "CREATE_AND_UPDATE")
    })), {})
  })
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for attribute in var.profile_mapping.attributes :
      contains(keys(local.profile_mapping_apply_on), attribute.apply_on)
    ])
    error_message = "Valid value for `profile_mapping.attributes[*].apply_on` is `CREATE_AND_UPDATE` or `CREATE`."
  }
}

variable "grant_types" {
  description = <<EOF
  (Optional) A set of OAuth 2.0 grant types. Valid values are `authorization_code`, `client_credentials`, `implicit`, `interaction_code`, `password`, `refresh_token`. Defaults to `["authorization_code"]`.
  EOF
  type        = set(string)
  default     = ["authorization_code"]
  nullable    = false

  validation {
    condition = alltrue([
      for type in var.grant_types :
      contains(["authorization_code", "client_credentials", "implicit", "interaction_code", "password", "refresh_token"], type)
    ])
    error_message = "Valid values for `grant_types` are `authorization_code`, `client_credentials`, `implicit`, `interaction_code`, `password`, or `refresh_token`."
  }
}

variable "response_types" {
  description = <<EOF
  (Optional) A set of OAuth 2.0 response types. Valid values are any combination of: `code`, `id_token`, `none`, and `token`. Defaults to `["code"]`.
  EOF
  type        = set(string)
  default     = ["code"]
  nullable    = false

  validation {
    condition = alltrue([
      for type in var.response_types :
      contains(["code", "id_token", "none", "token"], type)
    ])
    error_message = "Valid values for `response_types` are `code`, `id_token`, `none`, or `token`."
  }
}

variable "client_authentication" {
  description = <<EOF
  (Optional) A configurations for client authentication. `client_authentication` block as defined below.
    (Optional) `method` - The requested authentication method for the token endpoint. Valid values are `client_secret_basic`, `client_secret_jwt`, `client_secret_post`, `none`, `private_key_jwt`. Defaults to `none`.
    (Optional) `client_id` - The OAuth client ID. If set during creation, app is created with this id.
    (Optional) `pkce_required` - Require Proof Key for Code Exchange (PKCE) for additional verification. Defaults to `true`.
  EOF
  type = object({
    method        = optional(string, "none")
    client_id     = optional(string)
    pkce_required = optional(bool, true)
  })
  default  = {}
  nullable = false

  validation {
    condition     = contains(["client_secret_basic", "client_secret_jwt", "client_secret_post", "none", "private_key_jwt"], var.client_authentication.method)
    error_message = "Valid value for `client_authentication.method` is `client_secret_basic`, `client_secret_jwt`, `client_secret_post`, `none`, or `private_key_jwt`."
  }
}

variable "login" {
  description = <<EOF
  (Optional) A configurations for application login. `login` as defined below.
    (Required) `redirect_uris` - A set of redirect URIs for use in the redirect-based flow. This is required for all application types except `service`.
    (Optional) `post_logout_redirect_uris` - A set of post logout redirect URIs for redirection after logout.
    (Optional) `initiate_login_uri` - URI that initiates login.
    (Optional) `allow_wildcard_redirect` - Whether to allow wildcard redirect URIs. Defaults to `false`.
  EOF
  type = object({
    redirect_uris             = optional(set(string), [])
    post_logout_redirect_uris = optional(set(string), [])
    initiate_login_uri        = optional(string)
    allow_wildcard_redirect   = optional(bool, false)
  })
  default  = {}
  nullable = false
}

variable "oidc_id_token" {
  description = <<EOF
  (Optional) A configurations for OpenID Connect ID Token. `oidc_id_token` block as defined below.
    (Optional) `issuer_mode` - Whether the Okta Authorization Server uses the original Okta org domain URL or a custom domain URL as the issuer of ID token for this client. Valid values are `ORG_URL`, `CUSTOM_URL` or `DYNAMIC`. Defaults to `ORG_URL`.
    (Optional) `groups_claim_filter` - A configuration for filtering groups claim. `groups_claim_filter` block as defined below.
      (Required) `type` - The type of filter. Valid values are `STARTS_WITH`, `EQUALS`, `CONTAINS`, `REGEX`.
      (Required) `name` - A name of the claim that will be used in the token.
      (Required) `value` - A filter value for the list of groups.
  EOF
  type = object({
    issuer_mode = optional(string, "ORG_URL")
    groups_claim_filter = optional(object({
      type  = string
      name  = string
      value = string
    }))
  })
  default  = {}
  nullable = false

  validation {
    condition     = contains(["ORG_URL", "CUSTOM_URL", "DYNAMIC"], var.oidc_id_token.issuer_mode)
    error_message = "Valid value for `oidc_id_token.issuer_mode` is `ORG_URL`, `CUSTOM_URL` or `DYNAMIC`."
  }
  validation {
    condition     = var.oidc_id_token.groups_claim_filter == null || contains(["STARTS_WITH", "EQUALS", "CONTAINS", "REGEX"], var.oidc_id_token.groups_claim_filter.type)
    error_message = "Valid value for `oidc_id_token.groups_claim_filter.type` is `STARTS_WITH`, `EQUALS`, `CONTAINS`, or `REGEX`."
  }
}

variable "refresh_token" {
  description = <<EOF
  (Optional) A configurations for the refresh token of the OIDC application. Only effective if `refresh_token` is included in `grant_types`. `refresh_token` block as defined below.
    (Optional) `behavior` - The refresh token rotation behavior. Valid values are `ROTATE`, `STATIC`. Defaults to `STATIC`.
    (Optional) `rotation_grace_period` - The grace period in seconds during which the previous refresh token stays valid after the rotation. Okta accepts a value from `0` to `60`. Only effective if `behavior` is `ROTATE`. Defaults to `0`.
  EOF
  type = object({
    behavior              = optional(string, "STATIC")
    rotation_grace_period = optional(number, 0)
  })
  default  = {}
  nullable = false

  validation {
    condition     = contains(["ROTATE", "STATIC"], var.refresh_token.behavior)
    error_message = "Valid value for `refresh_token.behavior` is `ROTATE` or `STATIC`."
  }
  validation {
    condition     = var.refresh_token.rotation_grace_period >= 0 && var.refresh_token.rotation_grace_period <= 60
    error_message = "Valid value for `refresh_token.rotation_grace_period` is between `0` and `60`."
  }
}

variable "federation_broker_mode" {
  description = <<EOF
  (Optional) A configurations for Federation Broker Mode. `federation_broker_mode` block as defined below.
    (Optional) `enabled` - Whether to enable Federation Broker Mode. Improves app performance by granting access without the need to explicitly pre-assign your app to users. Access is managed by sign-on policies and any authorization rules in your application. Defaults to `false`.
  EOF
  type = object({
    enabled = optional(bool, false)
  })
  default  = {}
  nullable = false
}

variable "user_consent" {
  description = <<EOF
  (Optional) A configurations for user consent of the OIDC application. `user_consent` block as defined below.
    (Optional) `method` - The method of user consent. Whether user consent is required or implicit. Valid values are `REQUIRED`, `TRUSTED`. Defaults to `TRUSTED`.
    (Optional) `logo_uri` - URI that references a logo for the client.
    (Optional) `policy_uri` - URI to web page providing client policy document.
    (Optional) `tos_uri` - URI to web page providing client tos (terms of service).
  EOF
  type = object({
    method     = optional(string, "TRUSTED")
    logo_uri   = optional(string)
    policy_uri = optional(string)
    tos_uri    = optional(string)
  })
  default  = {}
  nullable = false

  validation {
    condition     = contains(["REQUIRED", "TRUSTED"], var.user_consent.method)
    error_message = "Valid value for `user_consent.method` is `REQUIRED` or `TRUSTED`."
  }
}

variable "sign_on" {
  description = <<EOF
  (Optional) A configurations for application sign-on. `sign_on` block as defined below.
    (Optional) `authentication_policy` - The ID of the authentication policy to associate to the application. If this is removed from the application the default sign-on-policy will be associated with this application.
    (Optional) `user_name_template` - A configuration for the user name template. `user_name_template` block as defined below.
      (Optional) `type` - The type of user name template. Valid values are `BUILT_IN`, `CUSTOM` or `NONE`. Defaults to `BUILT_IN`.
      (Optional) `template` - The template for the user name. Defaults to `$${source.login}`.
      (Optional) `suffix` - The suffix to append to the user name. Only applicable if `type` is `BUILT_IN`. Defaults to an empty string.
      (Optional) `push_status` - The push status for the user name template. Valid values are `PUSH`, `DONT_PUSH` or `NOT_CONFIGURED`. Defaults to `PUSH`.
  EOF
  type = object({
    authentication_policy = optional(string)
    user_name_template = optional(object({
      type        = optional(string, "BUILT_IN")
      template    = optional(string, "$${source.login}")
      suffix      = optional(string, "")
      push_status = optional(string, "PUSH")
    }), {})
  })
  default  = {}
  nullable = false

  validation {
    condition     = contains(["BUILT_IN", "CUSTOM", "NONE"], var.sign_on.user_name_template.type)
    error_message = "Valid value for `sign_on.user_name_template.type` is `BUILT_IN`, `CUSTOM`, or `NONE`."
  }
  validation {
    condition     = contains(["PUSH", "DONT_PUSH", "NOT_CONFIGURED"], var.sign_on.user_name_template.push_status)
    error_message = "Valid value for `sign_on.user_name_template.push_status` is `PUSH`, `DONT_PUSH`, or `NOT_CONFIGURED`."
  }
}

variable "notes" {
  description = <<EOF
  (Optional) A configurations for application notes. `notes` block as defined below.
    (Optional) `admin` - Application notes for admins.
    (Optional) `user` - Application notes for end users.
  EOF
  type = object({
    admin = optional(string, "")
    user  = optional(string, "")
  })
  default  = {}
  nullable = false
}

# variable "self_service" {
#   description = <<EOF
#   (Optional) Self-service configurations for the application. `self_service` block as defined below.
#     (Optional) `enabled` - Whether to enable self-service. Defaults to `false`.
#   EOF
#   type = object({
#     enabled = optional(bool, false)
#   })
#   default  = {}
#   nullable = false
# }
#
# variable "custom_error_page" {
#   description = "(Optional) The URL for custom error page."
#   type        = string
#   default     = null
#   nullable    = true
# }

variable "hide_app_on_ios" {
  description = "(Optional) Whether to hide application icon on mobile app. Defaults to `false`."
  type        = bool
  default     = false
  nullable    = false
}

variable "hide_app_on_web" {
  description = "(Optional) Whether to hide application icon on web. Defaults to `false`."
  type        = bool
  default     = false
  nullable    = false
}

variable "user_assignments" {
  description = <<EOF
  (Optional) A configurations to assign users for the Okta OIDC application. Each item of `user_assignments` block as defined below.
    (Required) `user` - The ID of the user to assign.
    (Optional) `profile` - JSON document containing application profile.
    (Optional) `username` - The username for the app user. In case the user is assigned to the app with SHARED_USERNAME_AND_PASSWORD credentials scheme, this field will be computed and should not be set.
    (Optional) `password` - The password for the app user.
  EOF
  type = list(object({
    user     = string
    profile  = optional(map(string), {})
    username = optional(string)
    password = optional(string)
  }))
  default  = []
  nullable = false
}

variable "group_assignments" {
  description = <<EOF
  (Optional) A configurations to assign groups for the Okta OIDC application. Each item of `group_assignments` block as defined below.
    (Required) `group` - The ID of the group to assign.
    (Optional) `priority` - A priority of group assignment
    (Optional) `profile` - JSON document containing application profile.
  EOF
  type = list(object({
    group    = string
    priority = optional(number)
    profile  = optional(map(string), {})
  }))
  default  = []
  nullable = false
}

variable "timeouts" {
  description = "(Optional) How long to wait for the OIDC application to be created/read/updated."
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
  })
  default  = {}
  nullable = false
}
