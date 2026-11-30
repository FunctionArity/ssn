require "test_helper"

class Doc::HeadquartersControllerTest < ActionDispatch::IntegrationTest
  test "should get index without authentication" do
    get doc_headquarters_url
    assert_response :success
  end

  test "should list headquarters" do
    get doc_headquarters_url
    assert_select "[data-headquarters-filter-target=card]", Headquarter.count
  end

  test "should get show without authentication" do
    get sede_url(headquarters(:one))
    assert_response :success
  end

  test "index canonical points to sedes" do
    get doc_headquarters_url
    assert_select "link[rel=canonical][href=?]", sedes_url
    assert_select "meta[name=description][content=?]", I18n.t("doc.headquarters.index.description")
  end

  test "show renders canonical and headquarter schema" do
    headquarter = headquarters(:one)
    get sede_url(headquarter.id)
    assert_select "link[rel=canonical][href=?]", sede_url(headquarter)

    schema = JSON.parse(css_select("script[type='application/ld+json']").first.text)
    assert_equal "Organization", schema["@type"]
    assert_equal headquarter.city, schema.dig("address", "addressLocality")
  end

  test "index answers 304 while no sede changes, and in another language renders again" do
    get doc_headquarters_url
    etag = response.etag

    get doc_headquarters_url, headers: { "If-None-Match" => etag }
    assert_response :not_modified

    get doc_headquarters_url(locale: "en"), headers: { "If-None-Match" => etag }
    assert_response :success
  end

  test "index renders again once a sede changes" do
    get doc_headquarters_url
    etag = response.etag

    headquarters(:two).update!(city: "Godoy Cruz")
    get doc_headquarters_url, headers: { "If-None-Match" => etag }
    assert_response :success
    assert_includes response.body, "Godoy Cruz"
  end

  test "show renders again once a contact of a public directory changes" do
    headquarter = headquarters(:one)
    get sede_url(headquarter)
    etag = response.etag

    get sede_url(headquarter), headers: { "If-None-Match" => etag }
    assert_response :not_modified

    contacts(:chaplain).update!(name: "P. Pedro Gómez")
    get sede_url(headquarter), headers: { "If-None-Match" => etag }
    assert_response :success
    assert_includes response.body, "P. Pedro Gómez"
  end
end
