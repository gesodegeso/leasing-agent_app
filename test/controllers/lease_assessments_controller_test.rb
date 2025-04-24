require "test_helper"

class LeaseAssessmentsControllerTest < ActionDispatch::IntegrationTest
  test "should get show" do
    get lease_assessments_show_url
    assert_response :success
  end

  test "should get update" do
    get lease_assessments_update_url
    assert_response :success
  end
end
