mock_provider "okta" {
  override_during = plan

  mock_data "okta_user_profile_mapping_source" {
    defaults = {
      id = "oty_default_user"
    }
  }

  mock_resource "okta_app_saml" {
    defaults = {
      id = "app_saml"
    }
  }
}

variables {
  name              = "test"
  preconfigured_app = "amazon_aws_sso"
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
          expression  = "user.department"
          push_status = "DONT_PUSH"
        }
      }
    }
  }

  assert {
    condition     = output.profile_mapping.source_id == "oty_default_user" && output.profile_mapping.target_id == "app_saml"
    error_message = "The mapping must flow from the default Okta user profile to this app, not in reverse."
  }

  assert {
    condition     = !okta_profile_mapping.this[0].delete_when_absent && !output.profile_mapping.always_apply
    error_message = "Unmanaged attributes must be preserved and existing users must not be reapplied by default."
  }

  assert {
    condition = output.profile_mapping.attributes == {
      title = {
        expression  = "user.title == null ? null : String.replace(user.title, \",\", \" -\")"
        push_status = "PUSH"
      }
      department = {
        expression  = "user.department"
        push_status = "DONT_PUSH"
      }
    }
    error_message = "Attribute names, expressions, default PUSH, and explicit DONT_PUSH must be preserved."
  }

  assert {
    condition     = length(okta_app_saml.this.attribute_statements) == 0
    error_message = "Profile mappings must not be added to SAML assertions."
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
        }
      }
    }
  }

  assert {
    condition     = output.profile_mapping.always_apply
    error_message = "Callers must be able to opt into reapplying mappings to existing users."
  }
}

run "rejects_empty_attributes" {
  command = plan

  variables {
    profile_mapping = {
      attributes = {}
    }
  }

  expect_failures = [var.profile_mapping]
}

run "rejects_unknown_push_status" {
  command = plan

  variables {
    profile_mapping = {
      attributes = {
        title = {
          expression  = "user.title"
          push_status = "NOT_CONFIGURED"
        }
      }
    }
  }

  expect_failures = [var.profile_mapping]
}
