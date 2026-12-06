require "application_system_test_case"

class Settings::GeminiProviderTabTest < ApplicationSystemTestCase
  PINNED_ENV = %w[LLM_PROVIDER OPENAI_URI_BASE OPENAI_MODEL OPENAI_ACCESS_TOKEN].freeze
  # The OpenAI-compatible fields, shown under both the OpenAI and Gemini tabs.
  SHARED_PANEL = "[data-provider-settings-target='panel'][data-provider='openai gemini']".freeze

  setup do
    sign_in @user = users(:family_admin)
    @user.update!(role: :super_admin)
    Rails.configuration.stubs(:app_mode).returns("self_hosted".inquiry)
    # Host values would lock the provider picker or the OpenAI-compatible fields.
    @pinned_env = PINNED_ENV.index_with { |key| ENV.delete(key) }
    Setting.llm_provider = "openai"
    Setting.openai_uri_base = nil
    Setting.openai_model = nil
  end

  teardown do
    Setting.llm_provider = nil
    Setting.openai_uri_base = nil
    Setting.openai_model = nil
    @pinned_env.each { |key, value| ENV[key] = value if value }
  end

  test "the Gemini tab points the OpenAI-compatible fields at Google, and the OpenAI tab points them back" do
    visit settings_hosting_path
    assert_no_text "Create an API key in"

    find("button[data-provider='gemini']").click

    assert_text "Create an API key in"
    within(SHARED_PANEL) do
      assert_field "API Base URL (Optional)", with: Provider::Openai::GEMINI_URI_BASE
      assert_field "Model (Optional)", with: Provider::Openai::GEMINI_DEFAULT_MODEL
    end
    assert_selector "button[data-provider='gemini'][aria-pressed='true']"

    find("button[data-provider='openai']").click

    assert_no_text "Create an API key in"
    within(SHARED_PANEL) do
      assert_field "API Base URL (Optional)", with: ""
      assert_field "Model (Optional)", with: ""
    end
    assert_selector "button[data-provider='openai'][aria-pressed='true']"
  end
end
