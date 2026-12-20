#!/usr/bin/env bats

load "$BATS_PLUGIN_PATH/load.bash"
load '../lib/shared'

# Uncomment the following line to debug stub failures
# export BUILDKITE_AGENT_STUB_DEBUG=/dev/tty

setup() {
  export BUILDKITE_PIPELINE_DEFAULT_BRANCH="default-value-from-setup"
  TEMPLATE_DIR=$(mktemp -d)
}

teardown() {
  rm -rf $TEMPLATE_DIR
}

function create_template_file() {
  local path="$1"
  local content="$2"
  mkdir -p "$(dirname "${path}")"
  echo "${content}" >"${path}"
}

@test "extract_key_from_template extracts key from valid template" {
  create_template_file "$TEMPLATE_DIR/valid_template.yaml" "key: example-key"
  key="$(extract_key_from_template "$TEMPLATE_DIR/valid_template.yaml")"

  assert_equal "${key}" "example-key"
}

@test "extract_key_from_template returns empty string for template without key" {
  create_template_file "$TEMPLATE_DIR/no_key_template.yaml" "name: example-name"
  key="$(extract_key_from_template "$TEMPLATE_DIR/no_key_template.yaml")"

  assert_equal "${key}" ""
}

@test "extract_key_from_template handles missing file gracefully" {
  key="$(extract_key_from_template "$TEMPLATE_DIR/missing_template.yaml")"

  assert_equal "${key}" ""
}

@test "extract_key_from_template extracts the first key when multiple keys have the same value" {
  create_template_file "$TEMPLATE_DIR/same_keys_template.yaml" "key: example-key\nkey: example-key"
  key="$(extract_key_from_template "$TEMPLATE_DIR/same_keys_template.yaml")"

  assert_equal "${key}" "example-key"
}

@test "extract_key_from_template extracts the first key when multiple keys have different values" {
  create_template_file "$TEMPLATE_DIR/different_keys_template.yaml" "key: first-key\nkey: second-key"
  key="$(extract_key_from_template "$TEMPLATE_DIR/different_keys_template.yaml")"

  assert_equal "${key}" "first-key"
}

@test "plugin_read_config returns the default when the variable is unset" {
  unset BUILDKITE_PLUGIN_STEP_TEMPLATES_STEP_TEMPLATE

  assert_equal "$(plugin_read_config "STEP_TEMPLATE" "fallback.yaml")" "fallback.yaml"
}

@test "plugin_read_list reads an indexed list in order" {
  export BUILDKITE_PLUGIN_STEP_TEMPLATES_AUTO_SELECTIONS_0="first"
  export BUILDKITE_PLUGIN_STEP_TEMPLATES_AUTO_SELECTIONS_1="second;with-var"

  assert_equal "$(plugin_read_list "AUTO_SELECTIONS")" $'first\nsecond;with-var'
}

@test "plugin_read_list reads a single non-list value" {
  export BUILDKITE_PLUGIN_STEP_TEMPLATES_AUTO_SELECTIONS="only-one"

  assert_equal "$(plugin_read_list "AUTO_SELECTIONS")" "only-one"
}

@test "plugin_read_list returns nothing when the setting is absent" {
  unset BUILDKITE_PLUGIN_STEP_TEMPLATES_AUTO_SELECTIONS BUILDKITE_PLUGIN_STEP_TEMPLATES_AUTO_SELECTIONS_0

  assert_equal "$(plugin_read_list "AUTO_SELECTIONS")" ""
}
