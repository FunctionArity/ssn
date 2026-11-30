require "test_helper"

class ServicesHelperTest < ActionView::TestCase
  setup do
    ActsAsTenant.current_tenant = headquarters(:one)
    # Tests use the null store; this one checks what gets cached.
    @cache = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
  end

  teardown do
    Rails.cache = @cache
    ActsAsTenant.current_tenant = nil
  end

  test "health_facilities_search_json lists the sede's facilities by name" do
    names = JSON.parse(health_facilities_search_json).pluck("name")

    assert_equal HealthFacility.order(:name).pluck(:name), names
  end

  test "health_facilities_search_json refreshes once a facility changes" do
    health_facilities_search_json
    health_facilities(:one).update!(name: "Hospital Renombrado")

    assert_includes JSON.parse(health_facilities_search_json).pluck("name"), "Hospital Renombrado"
  end

  test "health_facilities_search_json keeps each sede's list apart" do
    health_facilities_search_json
    ActsAsTenant.current_tenant = headquarters(:two)

    assert_equal HealthFacility.order(:name).pluck(:name), JSON.parse(health_facilities_search_json).pluck("name")
  end
end
