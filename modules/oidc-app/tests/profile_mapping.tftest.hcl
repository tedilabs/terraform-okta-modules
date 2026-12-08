mock_provider "okta" {
  override_during = plan

  mock_data "okta_user_profile_mapping_source" {
    defaults = {
      id = "oty_default_user"
    }
  }

  mock_resource "okta_app_oauth" {
    defaults = {
      id = "app_oidc"
    }
  }
}

mock_provider "okta" {
  alias = "apply"
}

variables {
  name = "test"
  type = "web"
  login = {
    redirect_uris = ["https://example.com/callback"]
  }
  telemetry = {
    enabled = false
  }
}

run "leaves_profile_mapping_unmanaged_by_default" {
  command = plan

  assert {
    condition     = length(okta_profile_mapping.this) == 0 && length(data.okta_user_profile_mapping_source.this) == 0
    error_message = "Existing callers must not create a mapping or query the profile mapping source."
  }

  assert {
    condition     = output.profile_mapping == null
    error_message = "An unmanaged profile mapping must return null."
  }
}

run "maps_user_attributes_to_the_app" {
  command = plan

  variables {
    profile_mapping = {
      attributes = {
        title = {
          expression = "user.title == null ? null : String.replace(user.title, \",\", \" -\")"
        }
        department = {
          expression = "user.department"
          apply_on   = "CREATE"
        }
      }
    }
  }

  assert {
    condition     = okta_profile_mapping.this[0].source_id == "oty_default_user" && okta_profile_mapping.this[0].target_id == "app_oidc"
    error_message = "The mapping must flow from the default Okta user profile to this app, not in reverse."
  }

  assert {
    condition     = !output.profile_mapping.exclusive_attribute_management_enabled && !okta_profile_mapping.this[0].delete_when_absent && !output.profile_mapping.always_apply
    error_message = "Unmanaged attributes must be preserved and existing users must not be reapplied by default."
  }

  assert {
    condition = output.profile_mapping == {
      exclusive_attribute_management_enabled = okta_profile_mapping.this[0].delete_when_absent
      always_apply                           = okta_profile_mapping.this[0].always_apply
      attributes = tomap({
        for attribute in okta_profile_mapping.this[0].mappings :
        attribute.id => {
          expression = attribute.expression
          apply_on   = attribute.push_status == "DONT_PUSH" ? "CREATE" : "CREATE_AND_UPDATE"
        }
      })
    }
    error_message = "The output must use actual resource attributes in the input structure, without internal IDs."
  }

  assert {
    condition = output.profile_mapping.attributes == tomap({
      title = {
        expression = "user.title == null ? null : String.replace(user.title, \",\", \" -\")"
        apply_on   = "CREATE_AND_UPDATE"
      }
      department = {
        expression = "user.department"
        apply_on   = "CREATE"
      }
    })
    error_message = "Attribute names, expressions, default CREATE_AND_UPDATE, and explicit CREATE must be preserved."
  }

  assert {
    condition = {
      for attribute in okta_profile_mapping.this[0].mappings :
      attribute.id => {
        expression  = attribute.expression
        push_status = attribute.push_status
      }
      } == {
      title = {
        expression  = var.profile_mapping.attributes.title.expression
        push_status = "PUSH"
      }
      department = {
        expression  = var.profile_mapping.attributes.department.expression
        push_status = "DONT_PUSH"
      }
    }
    error_message = "The provider must receive each expression unchanged, with CREATE_AND_UPDATE mapped to PUSH and CREATE mapped to DONT_PUSH."
  }

  assert {
    condition     = length(okta_app_oauth.this.groups_claim) == 0
    error_message = "Profile mappings must not add OIDC group claims."
  }
}

run "enables_exclusive_attribute_management" {
  command = plan

  variables {
    profile_mapping = {
      exclusive_attribute_management_enabled = true
      attributes = {
        title = {
          expression = "user.title"
        }
      }
    }
  }

  assert {
    condition     = output.profile_mapping.exclusive_attribute_management_enabled && okta_profile_mapping.this[0].delete_when_absent
    error_message = "Exclusive attribute management must enable deletion of mappings omitted from configuration."
  }
}

run "opts_in_to_reapplying_existing_users" {
  command = plan

  variables {
    profile_mapping = {
      always_apply = true
      attributes = {
        title = {
          expression = "user.title"
          apply_on   = "CREATE_AND_UPDATE"
        }
      }
    }
  }

  assert {
    condition     = output.profile_mapping.always_apply && okta_profile_mapping.this[0].always_apply
    error_message = "Callers must be able to opt into reapplying mappings to existing users."
  }
}

run "leaves_empty_attributes_unmanaged" {
  command = plan

  variables {
    profile_mapping = {
      exclusive_attribute_management_enabled = true
      always_apply                           = true
      attributes                             = {}
    }
  }

  assert {
    condition     = length(okta_profile_mapping.this) == 0 && length(data.okta_user_profile_mapping_source.this) == 0 && output.profile_mapping == null
    error_message = "Empty attributes must not create a mapping or query its source, even with exclusive management and always_apply enabled."
  }
}

run "defaults_empty_configuration" {
  command = plan

  variables {
    profile_mapping = {}
  }

  assert {
    condition     = length(var.profile_mapping.attributes) == 0 && !var.profile_mapping.always_apply && output.profile_mapping == null
    error_message = "An empty configuration must default to empty attributes and leave the mapping unmanaged."
  }
}

run "defaults_explicit_null_configuration" {
  command = plan

  variables {
    profile_mapping = null
  }

  assert {
    condition     = length(var.profile_mapping.attributes) == 0 && !var.profile_mapping.always_apply && output.profile_mapping == null
    error_message = "An explicit null must use the non-null variable default and leave the mapping unmanaged."
  }
}

run "rejects_unknown_apply_on" {
  command = plan

  variables {
    profile_mapping = {
      attributes = {
        title = {
          expression = "user.title"
          apply_on   = "PUSH"
        }
      }
    }
  }

  expect_failures = [var.profile_mapping]
}

run "creates_mapping_before_removal" {
  providers = {
    okta = okta.apply
  }

  command = apply

  variables {
    profile_mapping = {
      attributes = {
        title = {
          expression = "user.title"
        }
      }
    }
  }
}

run "allows_removing_managed_mapping" {
  providers = {
    okta = okta.apply
  }

  command = plan

  variables {
    profile_mapping = {}
  }

  assert {
    condition     = length(okta_profile_mapping.this) == 0 && output.profile_mapping == null
    error_message = "Clearing previously configured attributes must allow planning resource destruction."
  }
}
