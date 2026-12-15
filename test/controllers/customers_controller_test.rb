require "test_helper"

class CustomersControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:office) }

  test "lists customers" do
    get customers_path
    assert_response :success
    assert_match customers(:alice).name, response.body
    assert_match customers(:bob).name, response.body
  end

  test "searches customers by name" do
    get customers_path, params: { q: "Alice" }
    assert_response :success
    assert_match customers(:alice).name, response.body
    assert_no_match customers(:bob).name, response.body
  end

  test "shows a customer and their jobs" do
    get customer_path(customers(:alice))
    assert_response :success
    assert_match jobs(:carlos_morning).summary, response.body
  end

  test "creates a customer" do
    assert_difference -> { Customer.count } do
      post customers_path, params: {
        customer: { name: "Carol New", phone: "(555) 200-3333", address: "1 Pine St" }
      }
    end

    customer = Customer.order(:id).last
    assert_redirected_to customer_path(customer)
    assert_equal "Carol New", customer.name
  end

  test "creates a customer and continues to book a job" do
    post customers_path, params: {
      book_job: "1",
      customer: { name: "Dana Book", phone: "(555) 200-4444", address: "2 Pine St" }
    }

    customer = Customer.order(:id).last
    assert_redirected_to new_job_path(customer_id: customer.id)
  end

  test "rejects a customer without contact info" do
    assert_no_difference -> { Customer.count } do
      post customers_path, params: { customer: { name: "No Contact", address: "3 Pine St" } }
    end
    assert_response :unprocessable_entity
  end

  test "updates a customer" do
    patch customer_path(customers(:bob)), params: { customer: { phone: "(555) 999-0000" } }
    assert_redirected_to customer_path(customers(:bob))
    assert_equal "(555) 999-0000", customers(:bob).reload.phone
  end

  test "soft-deletes a customer with no jobs" do
    customer = Customer.create!(name: "Orphan", phone: "(555) 111-2222", address: "9 Alone Rd")

    assert_difference -> { Customer.count }, -1 do
      assert_no_difference -> { Customer.with_discarded.count } do
        delete customer_path(customer)
      end
    end
    assert_redirected_to customers_path
    assert Customer.with_discarded.find(customer.id).discarded?
  end

  test "soft-deletes a customer who has jobs without erasing history" do
    alice = customers(:alice)
    job_id = jobs(:carlos_morning).id

    assert_difference -> { Customer.count }, -1 do
      assert_no_difference -> { Job.with_discarded.count } do
        delete customer_path(alice)
      end
    end

    assert_redirected_to customers_path
    assert Customer.with_discarded.find(alice.id).discarded?
    assert Job.with_discarded.find(job_id).customer_id == alice.id
  end
end

