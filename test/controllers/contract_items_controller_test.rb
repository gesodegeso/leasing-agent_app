require "test_helper"

class ContractItemsControllerTest < ActionDispatch::IntegrationTest
  test "should get update" do
    get contract_items_update_url
    assert_response :success
  end
end
