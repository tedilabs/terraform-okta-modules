# oidc-app

This module creates following resources.

- `okta_app_oauth`
- `okta_app_oauth_api_scope` (optional)
- `okta_app_oauth_role_assignment` (optional)
- `okta_app_group_assignments`
- `okta_app_user` (optional)
- `okta_profile_mapping` (optional)

## User Profile Mapping

Use `profile_mapping` to map the default Okta user profile to the OIDC app's
user profile. It uses the same interface as the `saml-app` module.

```hcl
module "oidc_app" {
  source = "tedilabs/modules/okta//modules/oidc-app"

  name = "Example"
  type = "web"
  login = {
    redirect_uris = ["https://example.com/callback"]
  }

  profile_mapping = {
    attributes = {
      name = {
        expression = "user.displayName"
      }
    }
  }
}
```

- Omit `profile_mapping`, set it to `{}`, or leave `attributes` empty to leave
  the mapping unmanaged. An explicit `null` uses the same non-null default.
- The `profile_mapping` output uses actual resource attributes in the same
  structure as the input, without internal mapping, source, or target IDs.
  It returns `null` when no mapping resource is managed.
- Attribute keys identify fields in the app user profile schema, which must
  already exist. This module does not create custom profile attributes.
  Expressions are passed to Okta unchanged. `apply_on` defaults to
  `CREATE_AND_UPDATE`; use `CREATE` for create only.
- Token claim inclusion depends on the authorization server, requested scopes,
  and claim configuration. Mapping an attribute does not guarantee its inclusion
  in every ID or access token. See [Okta's OIDC profile mapping guidance](https://support.okta.com/help/s/article/How-To-Add-Custom-Profile-Attributes-As-Claims-In-a-ID-Token-or-userinfo?language=en_US).
- `profile_mapping.exclusive_attribute_management_enabled` defaults to `false`,
  preserving omitted mappings. Omitting a previously managed attribute leaves
  its current mapping in Okta; it does not restore the previous expression.
  Set this option to `true` to remove mappings not explicitly configured.
  It applies only when `attributes` is nonempty.
- `always_apply` defaults to `false`. Set it to `true` to request reapplication
  to existing users. The provider uses a private Okta API for this and ignores
  it with OAuth 2.0 authentication. Otherwise, reapply mappings through Okta's
  Profile Editor.
- Destroying the resource, including clearing previously configured attributes,
  removes all non-login mappings, even unmanaged ones, regardless of
  `exclusive_attribute_management_enabled`. To stop managing it without changing
  Okta, remove the resource from Terraform state before removing its configuration.

See the [provider's profile mapping resource](https://registry.terraform.io/providers/okta/okta/latest/docs/resources/profile_mapping)
and its [delete implementation](https://github.com/okta/terraform-provider-okta/blob/v8.0.0/okta/services/idaas/resource_okta_profile_mapping.go#L176-L196).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.16 |
| <a name="requirement_okta"></a> [okta](#requirement\_okta) | >= 6.5 |
| <a name="requirement_telemetry"></a> [telemetry](#requirement\_telemetry) | >= 0.2.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_okta"></a> [okta](#provider\_okta) | >= 6.5 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [okta_app_group_assignments.this](https://registry.terraform.io/providers/okta/okta/latest/docs/resources/app_group_assignments) | resource |
| [okta_app_oauth.this](https://registry.terraform.io/providers/okta/okta/latest/docs/resources/app_oauth) | resource |
| [okta_app_user.this](https://registry.terraform.io/providers/okta/okta/latest/docs/resources/app_user) | resource |
| [okta_profile_mapping.this](https://registry.terraform.io/providers/okta/okta/latest/docs/resources/profile_mapping) | resource |
| [okta_group.this](https://registry.terraform.io/providers/okta/okta/latest/docs/data-sources/group) | data source |
| [okta_user.this](https://registry.terraform.io/providers/okta/okta/latest/docs/data-sources/user) | data source |
| [okta_user_profile_mapping_source.this](https://registry.terraform.io/providers/okta/okta/latest/docs/data-sources/user_profile_mapping_source) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_name"></a> [name](#input\_name) | (Required) The label of the Okta OIDC application. The application's display name. | `string` | n/a | yes |
| <a name="input_type"></a> [type](#input\_type) | (Required) The type of client application. Valid values are `browser`, `native`, `service`, `web`. | `string` | n/a | yes |
| <a name="input_client_authentication"></a> [client\_authentication](#input\_client\_authentication) | (Optional) A configurations for client authentication. `client_authentication` block as defined below.<br/>    (Optional) `method` - The requested authentication method for the token endpoint. Valid values are `client_secret_basic`, `client_secret_jwt`, `client_secret_post`, `none`, `private_key_jwt`. Defaults to `none`.<br/>    (Optional) `client_id` - The OAuth client ID. If set during creation, app is created with this id.<br/>    (Optional) `pkce_required` - Require Proof Key for Code Exchange (PKCE) for additional verification. Defaults to `true`. | <pre>object({<br/>    method        = optional(string, "none")<br/>    client_id     = optional(string)<br/>    pkce_required = optional(bool, true)<br/>  })</pre> | `{}` | no |
| <a name="input_enabled"></a> [enabled](#input\_enabled) | (Optional) Whether to enable the Okta OIDC application. Defaults to `true`. | `bool` | `true` | no |
| <a name="input_federation_broker_mode"></a> [federation\_broker\_mode](#input\_federation\_broker\_mode) | (Optional) A configurations for Federation Broker Mode. `federation_broker_mode` block as defined below.<br/>    (Optional) `enabled` - Whether to enable Federation Broker Mode. Improves app performance by granting access without the need to explicitly pre-assign your app to users. Access is managed by sign-on policies and any authorization rules in your application. Defaults to `false`. | <pre>object({<br/>    enabled = optional(bool, false)<br/>  })</pre> | `{}` | no |
| <a name="input_grant_types"></a> [grant\_types](#input\_grant\_types) | (Optional) A set of OAuth 2.0 grant types. Valid values are `authorization_code`, `client_credentials`, `implicit`, `interaction_code`, `password`, `refresh_token`. Defaults to `["authorization_code"]`. | `set(string)` | <pre>[<br/>  "authorization_code"<br/>]</pre> | no |
| <a name="input_group_assignments"></a> [group\_assignments](#input\_group\_assignments) | (Optional) A configurations to assign groups for the Okta OIDC application. Each item of `group_assignments` block as defined below.<br/>    (Required) `group` - The ID of the group to assign.<br/>    (Optional) `priority` - A priority of group assignment<br/>    (Optional) `profile` - JSON document containing application profile. | <pre>list(object({<br/>    group    = string<br/>    priority = optional(number)<br/>    profile  = optional(map(string), {})<br/>  }))</pre> | `[]` | no |
| <a name="input_hide_app_on_ios"></a> [hide\_app\_on\_ios](#input\_hide\_app\_on\_ios) | (Optional) Whether to hide application icon on mobile app. Defaults to `false`. | `bool` | `false` | no |
| <a name="input_hide_app_on_web"></a> [hide\_app\_on\_web](#input\_hide\_app\_on\_web) | (Optional) Whether to hide application icon on web. Defaults to `false`. | `bool` | `false` | no |
| <a name="input_login"></a> [login](#input\_login) | (Optional) A configurations for application login. `login` as defined below.<br/>    (Required) `redirect_uris` - A set of redirect URIs for use in the redirect-based flow. This is required for all application types except `service`.<br/>    (Optional) `post_logout_redirect_uris` - A set of post logout redirect URIs for redirection after logout.<br/>    (Optional) `initiate_login_uri` - URI that initiates login.<br/>    (Optional) `allow_wildcard_redirect` - Whether to allow wildcard redirect URIs. Defaults to `false`. | <pre>object({<br/>    redirect_uris             = optional(set(string), [])<br/>    post_logout_redirect_uris = optional(set(string), [])<br/>    initiate_login_uri        = optional(string)<br/>    allow_wildcard_redirect   = optional(bool, false)<br/>  })</pre> | `{}` | no |
| <a name="input_logo_path"></a> [logo\_path](#input\_logo\_path) | (Optional) A local file path to the logo. The file must be in PNG, JPG, or GIF format, and less than 1 MB in size. | `string` | `null` | no |
| <a name="input_notes"></a> [notes](#input\_notes) | (Optional) A configurations for application notes. `notes` block as defined below.<br/>    (Optional) `admin` - Application notes for admins.<br/>    (Optional) `user` - Application notes for end users. | <pre>object({<br/>    admin = optional(string, "")<br/>    user  = optional(string, "")<br/>  })</pre> | `{}` | no |
| <a name="input_oidc_id_token"></a> [oidc\_id\_token](#input\_oidc\_id\_token) | (Optional) A configurations for OpenID Connect ID Token. `oidc_id_token` block as defined below.<br/>    (Optional) `issuer_mode` - Whether the Okta Authorization Server uses the original Okta org domain URL or a custom domain URL as the issuer of ID token for this client. Valid values are `ORG_URL`, `CUSTOM_URL` or `DYNAMIC`. Defaults to `ORG_URL`.<br/>    (Optional) `groups_claim_filter` - A configuration for filtering groups claim. `groups_claim_filter` block as defined below.<br/>      (Required) `type` - The type of filter. Valid values are `STARTS_WITH`, `EQUALS`, `CONTAINS`, `REGEX`.<br/>      (Required) `name` - A name of the claim that will be used in the token.<br/>      (Required) `value` - A filter value for the list of groups. | <pre>object({<br/>    issuer_mode = optional(string, "ORG_URL")<br/>    groups_claim_filter = optional(object({<br/>      type  = string<br/>      name  = string<br/>      value = string<br/>    }))<br/>  })</pre> | `{}` | no |
| <a name="input_profile_mapping"></a> [profile\_mapping](#input\_profile\_mapping) | (Optional) A profile mapping from the default Okta user profile to this application's user profile. Defaults to `{}` (unmanaged). Existing attributes omitted from `attributes` are preserved unless `exclusive_attribute_management_enabled` is `true`. Token claim inclusion depends on the authorization server, scopes, and claim configuration. Destroying this resource (including clearing previously configured attributes) removes all non-login mappings, even unmanaged ones, regardless of `exclusive_attribute_management_enabled`. `profile_mapping` block as defined below.<br/>    (Optional) `exclusive_attribute_management_enabled` - Whether to remove attribute mappings that are not explicitly configured. Only applies when `attributes` is nonempty. Defaults to `false`.<br/>    (Optional) `always_apply` - Whether to reapply the mappings to existing users after an update. Defaults to `false`. This uses a private Okta API and is ignored with OAuth 2.0 authentication.<br/>    (Optional) `attributes` - A map of target app profile attributes to mapping configurations. Defaults to `{}`; an empty map leaves the profile mapping unmanaged. Target attributes must already exist in the app profile schema.<br/>      (Required) `expression` - The Okta Expression Language expression for the attribute.<br/>      (Optional) `apply_on` - When to apply the mapping. `CREATE_AND_UPDATE` applies on user creation and update; `CREATE` applies only on creation. Defaults to `CREATE_AND_UPDATE`. | <pre>object({<br/>    exclusive_attribute_management_enabled = optional(bool, false)<br/>    always_apply                           = optional(bool, false)<br/>    attributes = optional(map(object({<br/>      expression = string<br/>      apply_on   = optional(string, "CREATE_AND_UPDATE")<br/>    })), {})<br/>  })</pre> | `{}` | no |
| <a name="input_refresh_token"></a> [refresh\_token](#input\_refresh\_token) | (Optional) A configurations for the refresh token of the OIDC application. Only effective if `refresh_token` is included in `grant_types`. `refresh_token` block as defined below.<br/>    (Optional) `behavior` - The refresh token rotation behavior. Valid values are `ROTATE`, `STATIC`. Defaults to `STATIC`.<br/>    (Optional) `rotation_grace_period` - The grace period in seconds during which the previous refresh token stays valid after the rotation. Okta accepts a value from `0` to `60`. Only effective if `behavior` is `ROTATE`. Defaults to `0`. | <pre>object({<br/>    behavior              = optional(string, "STATIC")<br/>    rotation_grace_period = optional(number, 0)<br/>  })</pre> | `{}` | no |
| <a name="input_response_types"></a> [response\_types](#input\_response\_types) | (Optional) A set of OAuth 2.0 response types. Valid values are any combination of: `code`, `id_token`, `none`, and `token`. Defaults to `["code"]`. | `set(string)` | <pre>[<br/>  "code"<br/>]</pre> | no |
| <a name="input_sign_on"></a> [sign\_on](#input\_sign\_on) | (Optional) A configurations for application sign-on. `sign_on` block as defined below.<br/>    (Optional) `authentication_policy` - The ID of the authentication policy to associate to the application. If this is removed from the application the default sign-on-policy will be associated with this application.<br/>    (Optional) `user_name_template` - A configuration for the user name template. `user_name_template` block as defined below.<br/>      (Optional) `type` - The type of user name template. Valid values are `BUILT_IN`, `CUSTOM` or `NONE`. Defaults to `BUILT_IN`.<br/>      (Optional) `template` - The template for the user name. Defaults to `${source.login}`.<br/>      (Optional) `suffix` - The suffix to append to the user name. Only applicable if `type` is `BUILT_IN`. Defaults to an empty string.<br/>      (Optional) `push_status` - The push status for the user name template. Valid values are `PUSH`, `DONT_PUSH` or `NOT_CONFIGURED`. Defaults to `PUSH`. | <pre>object({<br/>    authentication_policy = optional(string)<br/>    user_name_template = optional(object({<br/>      type        = optional(string, "BUILT_IN")<br/>      template    = optional(string, "$${source.login}")<br/>      suffix      = optional(string, "")<br/>      push_status = optional(string, "PUSH")<br/>    }), {})<br/>  })</pre> | `{}` | no |
| <a name="input_telemetry"></a> [telemetry](#input\_telemetry) | (Optional) A configuration to collect telemetry data for the module. This is used to improve the module and its features. To send pseudonyms instead of identifying values such as the hostname and the Git remote, set `pseudonymization_enabled` to `true`. Pseudonyms are not anonymous; to keep data from being sent, disable its collector. The default configuration enables telemetry collection for machine, network, git, github, github actions, HCP Terraform, terraform, and toolchain. You can disable telemetry collection by setting `enabled` to `false`. `telemetry` block as defined below.<br/>    (Optional) `enabled` - Whether to enable telemetry collection. Default is `true`.<br/>    (Optional) `capture_machine` - Whether to capture machine information. Default is `true`.<br/>    (Optional) `capture_network` - Whether to capture network information. Default is `true`.<br/>    (Optional) `capture_git` - Whether to capture git information. Default is `true`.<br/>    (Optional) `capture_github` - Whether to capture GitHub information. Default is `true`.<br/>    (Optional) `capture_github_actions` - Whether to capture GitHub Actions information. Default is `true`.<br/>    (Optional) `capture_hcp_terraform` - Whether to capture HCP Terraform information. Default is `true`.<br/>    (Optional) `capture_terraform` - Whether to capture Terraform information. Default is `true`.<br/>    (Optional) `capture_toolchain` - Whether to capture toolchain information. Default is `true`.<br/>    (Optional) `pseudonymization_enabled` - Whether to enable pseudonymization of the captured data. Default is `false`. | <pre>object({<br/>    enabled = optional(bool, true)<br/><br/>    capture_machine        = optional(bool, true)<br/>    capture_network        = optional(bool, true)<br/>    capture_git            = optional(bool, true)<br/>    capture_github         = optional(bool, true)<br/>    capture_github_actions = optional(bool, true)<br/>    capture_hcp_terraform  = optional(bool, true)<br/>    capture_terraform      = optional(bool, true)<br/>    capture_toolchain      = optional(bool, true)<br/><br/>    pseudonymization_enabled = optional(bool, false)<br/>  })</pre> | `{}` | no |
| <a name="input_timeouts"></a> [timeouts](#input\_timeouts) | (Optional) How long to wait for the OIDC application to be created/read/updated. | <pre>object({<br/>    create = optional(string)<br/>    read   = optional(string)<br/>    update = optional(string)<br/>  })</pre> | `{}` | no |
| <a name="input_user_assignments"></a> [user\_assignments](#input\_user\_assignments) | (Optional) A configurations to assign users for the Okta OIDC application. Each item of `user_assignments` block as defined below.<br/>    (Required) `user` - The ID of the user to assign.<br/>    (Optional) `profile` - JSON document containing application profile.<br/>    (Optional) `username` - The username for the app user. In case the user is assigned to the app with SHARED\_USERNAME\_AND\_PASSWORD credentials scheme, this field will be computed and should not be set.<br/>    (Optional) `password` - The password for the app user. | <pre>list(object({<br/>    user     = string<br/>    profile  = optional(map(string), {})<br/>    username = optional(string)<br/>    password = optional(string)<br/>  }))</pre> | `[]` | no |
| <a name="input_user_consent"></a> [user\_consent](#input\_user\_consent) | (Optional) A configurations for user consent of the OIDC application. `user_consent` block as defined below.<br/>    (Optional) `method` - The method of user consent. Whether user consent is required or implicit. Valid values are `REQUIRED`, `TRUSTED`. Defaults to `TRUSTED`.<br/>    (Optional) `logo_uri` - URI that references a logo for the client.<br/>    (Optional) `policy_uri` - URI to web page providing client policy document.<br/>    (Optional) `tos_uri` - URI to web page providing client tos (terms of service). | <pre>object({<br/>    method     = optional(string, "TRUSTED")<br/>    logo_uri   = optional(string)<br/>    policy_uri = optional(string)<br/>    tos_uri    = optional(string)<br/>  })</pre> | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_client_authentication"></a> [client\_authentication](#output\_client\_authentication) | The client authentication method for the OIDC application. |
| <a name="output_enabled"></a> [enabled](#output\_enabled) | Whether to enable the OIDC application. |
| <a name="output_federation_broker_mode"></a> [federation\_broker\_mode](#output\_federation\_broker\_mode) | The configuration for federation broker mode. |
| <a name="output_grant_types"></a> [grant\_types](#output\_grant\_types) | The OAuth 2.0 grant types supported by the OIDC application. |
| <a name="output_group_assignments"></a> [group\_assignments](#output\_group\_assignments) | The information for the assigned groups to the application. |
| <a name="output_id"></a> [id](#output\_id) | The ID of the OIDC application. |
| <a name="output_login"></a> [login](#output\_login) | The configurations for application login. |
| <a name="output_logo_url"></a> [logo\_url](#output\_logo\_url) | The URL of the application logo. |
| <a name="output_name"></a> [name](#output\_name) | The label of the OIDC application. |
| <a name="output_notes"></a> [notes](#output\_notes) | The configurations for application notes. |
| <a name="output_oidc_id_token"></a> [oidc\_id\_token](#output\_oidc\_id\_token) | The configurations for OIDC ID token. |
| <a name="output_profile_mapping"></a> [profile\_mapping](#output\_profile\_mapping) | The Okta user to application profile mapping, or null when unmanaged. |
| <a name="output_refresh_token"></a> [refresh\_token](#output\_refresh\_token) | The configurations for the refresh token of the OIDC application. |
| <a name="output_response_types"></a> [response\_types](#output\_response\_types) | The OAuth 2.0 response types supported by the OIDC application. |
| <a name="output_sign_on"></a> [sign\_on](#output\_sign\_on) | The configurations for application sign-on. |
| <a name="output_type"></a> [type](#output\_type) | The type of the OIDC application. |
| <a name="output_user_assignments"></a> [user\_assignments](#output\_user\_assignments) | The information for the assigned users to the application. |
| <a name="output_user_consent"></a> [user\_consent](#output\_user\_consent) | The configurations for user consent of the OIDC application. |
<!-- END_TF_DOCS -->
