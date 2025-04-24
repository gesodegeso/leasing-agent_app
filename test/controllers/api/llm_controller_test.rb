require "test_helper"

class Api::LlmControllerTest < ActionDispatch::IntegrationTest
  test "should get extract_text" do
    get api_llm_extract_text_url
    assert_response :success
  end

  test "should get assess_lease" do
    get api_llm_assess_lease_url
    assert_response :success
  end
end
