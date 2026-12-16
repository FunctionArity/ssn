require "test_helper"

class Api::V1::ServicesControllerTest < ActionDispatch::IntegrationTest
  include ApiTestHelper

  test "lists today's guard and its services" do
    travel_to guards(:one).due_date do
      get api_v1_services_url, headers: api_headers(users(:one)), as: :json
    end

    assert_response :success
    assert_equal guards(:one).id, json.dig("current_guard", "id")
    assert_equal guards(:one).services.order(:position).pluck(:id), json["services"].map { it["id"] }
    assert_equal "Rodriguez Pablo", json["services"].first.dig("created_by", "full_name")
  end

  test "without a guard today, lists the pending services of other guards" do
    travel_to guards(:one).due_date + 1.day do
      get api_v1_services_url, headers: api_headers(users(:one)), as: :json
    end

    assert_nil json["current_guard"]
    assert_empty json["services"]
    pending = json["pending_other_services"]
    assert_includes pending.map { it["id"] }, services(:one).id
    assert_not_includes pending.map { it["id"] }, services(:completed_one).id
    assert_equal "2026-03-01", pending.find { it["id"] == services(:one).id }["guard_due_date"]
  end

  test "searches by name" do
    get api_v1_services_url(full_name: " juan perez "), headers: api_headers(users(:one)), as: :json

    assert_equal({ "full_name" => "juan perez" }, json["filters"])
    assert_equal [ services(:one).id ], json["results"].map { it["id"] }
    assert_equal 1, json["results_count"]
  end

  test "shows a service with its details and guard" do
    get api_v1_service_url(services(:one)), headers: api_headers(users(:one)), as: :json

    assert_response :success
    service = json["service"]
    assert_equal "Juan Pérez", service["full_name"]
    assert_equal guards(:one).id, service.dig("guard", "id")
    assert_equal services(:one).comments.count, service["comments_count"]
  end

  test "doesn't show another sede's service" do
    service = ActsAsTenant.with_tenant(headquarters(:two)) do
      vocal = User.create!(email: "vocal@quito.test", first_name: "Ana", last_name: "Quiteña", role: :vocal, password: "password123")
      setup = GuardSetup.create!(day_number: 1, vocal: vocal, guardian_ids: [ vocal.id ])
      guard = Guard.create!(guard_setup: setup, day_number: 1, due_date: Date.current, vocal: vocal, priest: vocal, guardian_ids: [ vocal.id ])
      guard.services.create!(full_name: "Servicio Quiteño", due_date: Date.current, created_by: vocal)
    end

    get api_v1_service_url(service), headers: api_headers(users(:one)), as: :json

    assert_response :not_found
  end

  test "creates a service in the name of the token's user" do
    params = { service: { full_name: "Carlos García", due_date: "2026-03-01", guard_id: guards(:one).id, age: 82 } }

    assert_difference("Service.count") do
      post api_v1_services_url, params: params, headers: api_headers(users(:vocal_guardian)), as: :json
    end

    assert_response :created
    service = Service.last
    assert_equal api_v1_service_url(service), response.location
    assert_equal "Carlos García", json.dig("service", "full_name")
    assert_equal 82, json.dig("service", "age")
    assert_equal guards(:one).id, json.dig("service", "guard", "id")
    assert_equal users(:vocal_guardian), service.created_by
  end

  test "doesn't create an invalid service" do
    params = { service: { full_name: "", due_date: "", guard_id: guards(:one).id } }

    assert_no_difference("Service.count") do
      post api_v1_services_url, params: params, headers: api_headers(users(:one)), as: :json
    end

    assert_response :unprocessable_entity
    assert_includes json["errors"].keys, "full_name"
    assert_includes json["errors"].keys, "due_date"
  end

  test "doesn't let a guardian create a service in a guard they're not part of" do
    params = { service: { full_name: "Carlos García", due_date: "2026-03-01", guard_id: guards(:one).id } }

    assert_no_difference("Service.count") do
      post api_v1_services_url, params: params, headers: api_headers(users(:two)), as: :json
    end

    assert_response :forbidden
  end

  test "updates a service" do
    patch api_v1_service_url(services(:one)), params: { service: { full_name: "Nombre Actualizado", priority: "urgent" } },
                                              headers: api_headers(users(:one)), as: :json

    assert_response :success
    assert_equal "Nombre Actualizado", json.dig("service", "full_name")
    assert_equal "urgent", json.dig("service", "priority")
    assert_equal "Nombre Actualizado", services(:one).reload.full_name
  end

  test "doesn't update a service with invalid data" do
    patch api_v1_service_url(services(:one)), params: { service: { full_name: "" } }, headers: api_headers(users(:one)), as: :json

    assert_response :unprocessable_entity
    assert_includes json["errors"].keys, "full_name"
    assert_equal "Juan Pérez", services(:one).reload.full_name
  end

  test "a vocal moves a service to another guard" do
    other_guard = Guard.create!(day_number: 2, due_date: Date.current, status: :open, vocal: users(:one), priest: users(:two),
                                guard_setup: guard_setups(:one), guardians: [ users(:one) ])

    patch api_v1_service_url(services(:one)), params: { service: { guard_id: other_guard.id } }, headers: api_headers(users(:one)), as: :json

    assert_response :success
    assert_equal other_guard, services(:one).reload.guard
  end

  test "a guardian can't move a service to another guard" do
    guardian = users(:two).tap { it.update_columns(role: User.roles[:guardian]) }
    guards(:one).guardians << guardian
    other_guard = Guard.create!(day_number: 2, due_date: Date.current, status: :open, vocal: users(:one), priest: users(:two),
                                guard_setup: guard_setups(:one), guardians: [ users(:one) ])

    patch api_v1_service_url(services(:one)), params: { service: { full_name: "Actualizado", guard_id: other_guard.id } },
                                              headers: api_headers(guardian), as: :json

    assert_response :success
    assert_equal guards(:one), services(:one).reload.guard
    assert_equal "Actualizado", services(:one).full_name
  end

  test "doesn't let a guardian outside the guard update a service" do
    patch api_v1_service_url(services(:one)), params: { service: { full_name: "Actualizado" } }, headers: api_headers(users(:two)), as: :json

    assert_response :forbidden
    assert_equal "Juan Pérez", services(:one).reload.full_name
  end

  test "deletes a service" do
    assert_difference("Service.count", -1) do
      delete api_v1_service_url(services(:one)), headers: api_headers(users(:one)), as: :json
    end

    assert_response :no_content
  end

  test "doesn't let a guardian outside the guard delete a service" do
    assert_no_difference("Service.count") do
      delete api_v1_service_url(services(:one)), headers: api_headers(users(:two)), as: :json
    end

    assert_response :forbidden
  end

  test "doesn't delete another sede's service" do
    service = ActsAsTenant.with_tenant(headquarters(:two)) do
      vocal = User.create!(email: "vocal@quito.test", first_name: "Ana", last_name: "Quiteña", role: :vocal, password: "password123")
      setup = GuardSetup.create!(day_number: 1, vocal: vocal, guardian_ids: [ vocal.id ])
      guard = Guard.create!(guard_setup: setup, day_number: 1, due_date: Date.current, vocal: vocal, priest: vocal, guardian_ids: [ vocal.id ])
      guard.services.create!(full_name: "Servicio Quiteño", due_date: Date.current, created_by: vocal)
    end

    assert_no_difference(-> { Service.unscoped.count }) do
      delete api_v1_service_url(service), headers: api_headers(users(:one)), as: :json
    end

    assert_response :not_found
  end
end
