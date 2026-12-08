###################################################
# Okta User to Application Profile Mapping
###################################################

data "okta_user_profile_mapping_source" "this" {
  count = length(var.profile_mapping.attributes) > 0 ? 1 : 0
}

resource "okta_profile_mapping" "this" {
  count = length(var.profile_mapping.attributes) > 0 ? 1 : 0

  source_id = data.okta_user_profile_mapping_source.this[0].id
  target_id = okta_app_saml.this.id

  delete_when_absent = var.profile_mapping.exclusive_attribute_management_enabled
  always_apply       = var.profile_mapping.always_apply

  dynamic "mappings" {
    for_each = var.profile_mapping.attributes

    content {
      id          = mappings.key
      expression  = mappings.value.expression
      push_status = mappings.value.apply_on == "CREATE" ? "DONT_PUSH" : "PUSH"
    }
  }

  lifecycle {
    # The provider deletes all non-login mappings, including unmanaged ones.
    prevent_destroy = true
  }
}
