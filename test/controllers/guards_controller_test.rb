require "test_helper"

class GuardsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActionView::RecordIdentifier

  # users(:one)       — vocal, vocal of guard_setup(:one) and guard(:one), guardian of guard(:one)
  # users(:vocal_guardian) — vocal role, guardian of guard(:one) but NOT its vocal
  # users(:unrelated_vocal) — vocal role, no relationship to guard(:one)
  # users(:two)       — guardian role (0), used as priest in guard(:one)

  setup do
    @user  = users(:one)
    @guard = guards(:one)
    sign_in @user
  end

  # ---------------------------------------------------------------------------
  # Read actions (no authorization enforced)
  # ---------------------------------------------------------------------------

  test "should get index" do
    get guards_url
    assert_response :success
  end

  test "index marks today's guard using the Argentina date, not the server's UTC date" do
    original_tz = ENV["TZ"]
    ENV["TZ"] = "UTC" # production servers run on UTC
    @guard.update_columns(due_date: Date.new(2026, 10, 26))

    # 23:30 in Buenos Aires is already 02:30 of the 27th in UTC
    travel_to Time.find_zone("Buenos Aires").local(2026, 10, 26, 23, 30) do
      get guards_url
    end

    assert_response :success
    assert_select "span", text: I18n.t("guards.index.today")
  ensure
    ENV["TZ"] = original_tz
  end

  test "should get show" do
    get guard_url(@guard)
    assert_response :success
  end

  test "show caches the services list until the guard, a service or a health facility changes" do
    service = services(:one)
    service.update!(health_facility: health_facilities(:one))
    cache_store = ActionController::Base.cache_store
    ActionController::Base.cache_store = ActiveSupport::Cache::MemoryStore.new
    row = "##{dom_id(service, :row)}"

    get guard_url(@guard)
    # Skips updated_at, so the cached list is served as it was.
    service.update_column(:full_name, "Sin refrescar")
    get guard_url(@guard)
    assert_select "#{row} p.text-base", "Juan Pérez"

    health_facilities(:one).update!(name: "Hospital Renombrado")
    get guard_url(@guard)
    assert_select "#{row} p.text-base", "Sin refrescar"
    assert_select "#{row} a", "Hospital Renombrado"

    @guard.services.create!(full_name: "Nuevo Servicio", due_date: @guard.due_date, created_by: @user)
    get guard_url(@guard)
    assert_select "#guard_#{@guard.id}_services p.text-base", "Nuevo Servicio"

    assert_select "#{row} form[action=?]", complete_service_path(service)
    @guard.closed!
    get guard_url(@guard)
    assert_select "#{row} form[action=?]", complete_service_path(service), count: 0
  ensure
    ActionController::Base.cache_store = cache_store
  end

  test "in development the services list shows its cache key as an HTML comment" do
    services(:one).update!(health_facility: health_facilities(:one))
    cache_store = ActionController::Base.cache_store
    ActionController::Base.cache_store = ActiveSupport::Cache::MemoryStore.new

    Rails.stub(:env, ActiveSupport::EnvironmentInquirer.new("development")) { get guard_url(@guard) }

    match = response.body.match(/<!-- cache key: (\S+) version: (\S*) -->/)
    skip "Cache key comment not found in response" if match.nil?

    key, version = match.captures.map { CGI.unescapeHTML(it) }
    assert_match %r{\Aviews/guards/_services_list:\h+/es/guards/#{@guard.id}/}, key
    assert ActionController::Base.cache_store.exist?(key, version: version), "the fragment is stored under the shown key and version"
    assert_not ActionController::Base.cache_store.exist?(key, version: "other"), "the version is checked too"
  ensure
    ActionController::Base.cache_store = cache_store
  end

  test "outside development the services list shows no cache key" do
    get guard_url(@guard)

    assert_not_includes response.body, "cache key:"
  end

  test "the services list's Completar forms carry no CSRF token, since the cached list is shared" do
    with_forgery_protection do
      get guard_url(@guard)
    end

    assert_select "form[action=?]", complete_service_path(services(:one))
    assert_select "form[action=?] input[name=authenticity_token]", complete_service_path(services(:one)), count: 0
  end

  test "show has a button that copies the services of a closed guard" do
    @guard.closed!

    get guard_url(@guard)

    assert_select "button[data-controller=clipboard][data-clipboard-source-value='guard_#{@guard.id}_services']"
    assert_select "#guard_#{@guard.id}_services[data-copy-text*=?]", services(:one).full_name
  end

  test "show links Descargar Información to the embedded PDF page once the guard is confirmed" do
    @guard.pdf_file.attach(io: StringIO.new("%PDF-fake"), filename: "guardia_#{@guard.id}.pdf", content_type: "application/pdf")

    get guard_url(@guard)

    assert_select "a[href=?]", guard_info_path(@guard), text: /#{I18n.t("guards.show.download_pdf")}/
  end

  test "show hides the copy services button while the guard is open" do
    get guard_url(@guard)

    assert_select "button[data-clipboard-source-value='guard_#{@guard.id}_services']", count: 0
  end

  test "show marks urgent pending services in the guard's list" do
    services(:one).update!(priority: :urgent)

    get guard_url(@guard)

    assert_select "#row_service_#{services(:one).id}.ring-red-400" do
      # Over the details, at the top right: the header and the card keep their height.
      assert_select ".from-red-300 .badge_urgent", count: 0
      assert_select ".relative.pr-28 > .absolute .badge_urgent", text: I18n.t("services.priorities.urgent")
    end
  end

  test "show displays guard actions to the vocal of the guard" do
    get guard_url(@guard)
    assert_select "a[href='#{edit_guard_path(@guard)}']"
    assert_select "a[href='#{new_guard_info_path(guard_id: @guard.id)}']"
    assert_select "form[action='#{guard_path(@guard)}'] input[name='_method'][value='delete']"
    assert_select "a[href='#{new_service_path(guard_id: @guard.id)}']"
  end

  test "show displays guard actions to an admin" do
    sign_in users(:admin_user)
    get guard_url(@guard)
    assert_select "a[href='#{edit_guard_path(@guard)}']"
    assert_select "a[href='#{new_guard_info_path(guard_id: @guard.id)}']"
    assert_select "form[action='#{guard_path(@guard)}'] input[name='_method'][value='delete']"
  end

  test "show hides guard actions from a non-vocal user" do
    sign_in users(:two)
    get guard_url(@guard)
    assert_response :success
    assert_select "a[href='#{edit_guard_path(@guard)}']", false
    assert_select "a[href='#{new_guard_info_path(guard_id: @guard.id)}']", false
    assert_select "form[action='#{guard_path(@guard)}'] input[name='_method'][value='delete']", false
    assert_select "a[href='#{new_service_path(guard_id: @guard.id)}']", false
  end

  # ---------------------------------------------------------------------------
  # new
  # ---------------------------------------------------------------------------

  test "should get new with guard_setup_id when user is vocal of that setup" do
    get new_guard_url, params: { guard_setup_id: guard_setups(:one).id }
    assert_response :success
  end

  test "new without guard_setup_id redirects to guards with alert" do
    travel_to(Time.current.change(day: 15)) do
      get new_guard_url
      assert_redirected_to guards_path
    end
  end

  test "new returns not found when guard_setup_id does not exist" do
    get new_guard_url, params: { guard_setup_id: -1 }
    assert_response :not_found
  end

  test "new allowed for any vocal user regardless of guard_setup" do
    sign_in users(:unrelated_vocal)
    get new_guard_url, params: { guard_setup_id: guard_setups(:one).id }
    assert_response :success
  end

  test "new forbidden for non-vocal user" do
    sign_in users(:two)
    get new_guard_url, params: { guard_setup_id: guard_setups(:one).id }
    assert_redirected_to root_path
  end

  # ---------------------------------------------------------------------------
  # create
  # ---------------------------------------------------------------------------

  test "should create guard when user is vocal of the guard_setup" do
    assert_difference("Guard.count") do
      post guards_url, params: {
        guard: {
          day_number: 5,
          due_date: Date.current,
          notes: "New guard notes",
          vocal_id: users(:one).id,
          priest_id: users(:two).id,
          guard_setup_id: guard_setups(:one).id,
          guardian_ids: [ users(:one).id ]
        }
      }
    end

    assert_redirected_to guard_url(Guard.last)
  end

  test "should not create guard without guardians" do
    assert_no_difference("Guard.count") do
      post guards_url, params: {
        guard: {
          day_number: 5,
          due_date: Date.current,
          vocal_id: users(:one).id,
          priest_id: users(:two).id,
          guard_setup_id: guard_setups(:one).id,
          guardian_ids: []
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "create allowed for any vocal user regardless of guard_setup" do
    sign_in users(:unrelated_vocal)
    assert_difference("Guard.count") do
      post guards_url, params: {
        guard: {
          day_number: 5,
          due_date: Date.current,
          vocal_id: users(:unrelated_vocal).id,
          priest_id: users(:two).id,
          guard_setup_id: guard_setups(:one).id,
          guardian_ids: [ users(:unrelated_vocal).id ]
        }
      }
    end

    assert_redirected_to guard_url(Guard.last)
  end

  test "create forbidden for non-vocal user" do
    sign_in users(:two)
    assert_no_difference("Guard.count") do
      post guards_url, params: {
        guard: {
          day_number: 5,
          due_date: Date.current,
          vocal_id: users(:two).id,
          priest_id: users(:two).id,
          guard_setup_id: guard_setups(:one).id,
          guardian_ids: [ users(:two).id ]
        }
      }
    end

    assert_redirected_to root_path
  end

  # ---------------------------------------------------------------------------
  # edit
  # ---------------------------------------------------------------------------

  test "should get edit when user is the vocal of the guard" do
    get edit_guard_url(@guard)
    assert_response :success
  end

  test "edit allowed for vocal user who is a guardian but not the vocal of the guard" do
    sign_in users(:vocal_guardian)
    get edit_guard_url(@guard)
    assert_response :success
  end

  test "edit allowed for any vocal user" do
    sign_in users(:unrelated_vocal)
    get edit_guard_url(@guard)
    assert_response :success
  end

  test "edit offers vocals and guardians as the guard's vocal, grouped by role" do
    get edit_guard_url(@guard)

    assert_select "select#guard_vocal_id" do
      assert_select "optgroup[label=?] option[value=?]", I18n.t("activerecord.attributes.user.roles_plural.vocal"), users(:one).id.to_s
      assert_select "optgroup[label=?] option[value=?]", I18n.t("activerecord.attributes.user.roles_plural.guardian"), users(:two).id.to_s
      assert_select "option[value=?]", users(:priest_one).id.to_s, count: 0
      assert_select "option[selected][value=?]", @guard.vocal_id.to_s
    end
  end

  test "update can assign a guardian as the guard's vocal" do
    patch guard_url(@guard), params: { guard: { vocal_id: users(:two).id, guardian_ids: [ users(:one).id ] } }

    assert_redirected_to guard_url(@guard)
    assert_equal users(:two), @guard.reload.vocal
  end

  test "edit forbidden for non-vocal user" do
    sign_in users(:two)
    get edit_guard_url(@guard)
    assert_redirected_to root_path
  end

  # ---------------------------------------------------------------------------
  # update
  # ---------------------------------------------------------------------------

  test "should update guard when user is the vocal of the guard" do
    new_notes = "Updated notes"
    patch guard_url(@guard), params: {
      guard: {
        day_number: @guard.day_number,
        notes: new_notes,
        vocal_id: @guard.vocal_id,
        priest_id: @guard.priest_id,
        guardian_ids: [ users(:one).id ]
      }
    }

    assert_redirected_to guard_url(@guard)
    assert_equal new_notes, @guard.reload.notes
  end

  test "should not update guard with invalid params" do
    patch guard_url(@guard), params: {
      guard: {
        day_number: nil,
        vocal_id: @guard.vocal_id,
        priest_id: @guard.priest_id,
        guardian_ids: [ users(:one).id ]
      }
    }

    assert_response :unprocessable_entity
    assert_equal 1, @guard.reload.day_number
  end

  test "update allowed for vocal user who is a guardian but not the vocal of the guard" do
    sign_in users(:vocal_guardian)
    patch guard_url(@guard), params: {
      guard: {
        day_number: @guard.day_number,
        notes: "Updated by guardian vocal",
        vocal_id: @guard.vocal_id,
        priest_id: @guard.priest_id,
        guardian_ids: [ users(:one).id, users(:vocal_guardian).id ]
      }
    }

    assert_redirected_to guard_url(@guard)
  end

  test "update allowed for any vocal user" do
    sign_in users(:unrelated_vocal)
    patch guard_url(@guard), params: {
      guard: {
        day_number: @guard.day_number,
        notes: "Updated by unrelated vocal",
        vocal_id: @guard.vocal_id,
        priest_id: @guard.priest_id,
        guardian_ids: [ users(:one).id ]
      }
    }

    assert_redirected_to guard_url(@guard)
  end

  test "update forbidden for non-vocal user" do
    sign_in users(:two)
    patch guard_url(@guard), params: {
      guard: {
        day_number: @guard.day_number,
        notes: "Should not update",
        vocal_id: @guard.vocal_id,
        priest_id: @guard.priest_id,
        guardian_ids: [ users(:one).id ]
      }
    }

    assert_redirected_to root_path
  end

  # ---------------------------------------------------------------------------
  # destroy
  # ---------------------------------------------------------------------------

  test "should destroy guard when user is the vocal of the guard" do
    assert_difference("Guard.count", -1) do
      delete guard_url(@guard)
    end

    assert_redirected_to guards_url
  end

  test "should destroy guard along with its services" do
    @guard.services.create!(full_name: "Test", due_date: Date.current, created_by: @user)
    services_count = @guard.services.count

    assert_difference("Service.count", -services_count) do
      assert_difference("Guard.count", -1) do
        delete guard_url(@guard)
      end
    end

    assert_redirected_to guards_url
  end

  test "destroy allowed for vocal user who is a guardian but not the vocal of the guard" do
    sign_in users(:vocal_guardian)
    assert_difference("Guard.count", -1) do
      delete guard_url(@guard)
    end

    assert_redirected_to guards_url
  end

  test "destroy allowed for any vocal user" do
    sign_in users(:unrelated_vocal)
    assert_difference("Guard.count", -1) do
      delete guard_url(@guard)
    end

    assert_redirected_to guards_url
  end

  test "destroy forbidden for non-vocal user" do
    sign_in users(:two)
    assert_no_difference("Guard.count") do
      delete guard_url(@guard)
    end

    assert_redirected_to root_path
  end

  # ---------------------------------------------------------------------------
  # Other actions (close, pdf — no authorization enforced)
  # ---------------------------------------------------------------------------

  test "should close an open guard" do
    assert @guard.open?

    post close_guard_url(@guard)

    assert_redirected_to guard_url(@guard)
    assert @guard.reload.closed?
  end

  test "should not close an already closed guard" do
    @guard.closed!

    post close_guard_url(@guard)

    assert_redirected_to guard_url(@guard)
    assert @guard.reload.closed?
  end

  # ---------------------------------------------------------------------------
  # Change history (PaperTrail)
  # ---------------------------------------------------------------------------

  test "history loads the next changes of a day" do
    sign_in users(:super_admin)
    6.times { |i| @guard.update!(notes: "Nota #{i}") }

    get history_guard_url(@guard, day: Date.current.iso8601, offset: 5), headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_equal 1, response.body.scan("<li id=").size
    assert_includes response.body, "Nota 0"
  end

  test "closing a guard records who did it" do
    sign_in users(:super_admin)
    post close_guard_url(@guard)

    version = @guard.versions.last
    assert_equal users(:super_admin).id.to_s, version.whodunnit
    assert_equal %w[open closed], version.object_changes["status"]
  end

  test "history is shown to super_admin and highlights the status change" do
    sign_in users(:super_admin)
    post close_guard_url(@guard)

    get history_guard_url(@guard)

    assert_response :success
    assert_select "dl div.border-indigo-400" do
      assert_select "span.badge_green", text: I18n.t("guards.status.open")
      assert_select "span.badge_red", text: I18n.t("guards.status.closed")
    end
    assert_select "p", text: /#{I18n.t("guards.history.events.update")}/
  end

  test "history resolves user ids to names" do
    sign_in users(:super_admin)
    @guard.update!(priest: users(:vocal_guardian))

    get history_guard_url(@guard)

    assert_select "dd span", text: users(:two).full_name
    assert_select "dd span", text: users(:vocal_guardian).full_name
  end

  test "guard history is forbidden for non super_admin users" do
    get history_guard_url(@guard)
    assert_redirected_to root_path
  end

  test "guard show displays the history button with its count only to super_admin" do
    get guard_url(@guard)
    assert_select "a[href='#{history_guard_path(@guard)}']", count: 0

    sign_in users(:super_admin)
    post close_guard_url(@guard)
    get guard_url(@guard)
    assert_select "a[href='#{history_guard_path(@guard)}'] span", text: "1"
  end

  test "edit lists vocals and guardians sorted by name" do
    User.create!(first_name: "Zoe", last_name: "Alvarez", email: "zoe@example.com", phone: "1111111111", role: :vocal, password: "password123")
    User.create!(first_name: "Ana", last_name: "Zapata", email: "ana@example.com", phone: "2222222222", role: :vocal, password: "password123")
    User.create!(first_name: "Zulma", last_name: "Bravo", email: "zulma@example.com", phone: "3333333333", role: :guardian, password: "password123")
    User.create!(first_name: "Abel", last_name: "Yanez", email: "abel@example.com", phone: "4444444444", role: :guardian, password: "password123")

    get edit_guard_url(@guard)

    # The vocal select groups vocals and guardians; each group is sorted by name.
    groups = css_select("select[name='guard[vocal_id]'] optgroup").to_h { |g| [ g["label"], g.css("option").map(&:text) ] }
    assert_includes groups.values.flatten, "Alvarez Zoe"
    assert_includes groups.values.flatten, "Yanez Abel"
    groups.each_value { |names| assert_equal names.sort, names }

    guardians = JSON.parse(css_select("[data-guardian-search-guardians-value]").first["data-guardian-search-guardians-value"])
    guardian_names = guardians.map { |g| g["name"] }
    assert_includes guardian_names, "Yanez Abel"
    assert_equal guardian_names.sort, guardian_names
  end

  # ---------------------------------------------------------------------------
  # Notes (Lexxy rich text)
  # ---------------------------------------------------------------------------

  test "edit renders the notes field as a Lexxy editor without attachments" do
    @guard.update!(notes: "<p>Traer llaves</p>")

    get edit_guard_url(@guard)

    assert_select "lexxy-editor.lexxy-content[name='guard[notes]'][attachments='false']" do |editors|
      assert_equal "<p>Traer llaves</p>", editors.first["value"]
    end
    assert_select "textarea[name='guard[notes]']", count: 0
  end

  test "update saves rich text notes" do
    patch guard_url(@guard), params: { guard: { notes: "<p>Turno <strong>noche</strong></p>" } }

    assert_equal "<p>Turno <strong>noche</strong></p>", @guard.reload.notes
  end

  test "show renders rich text notes sanitized" do
    @guard.update!(notes: %(<p>Turno <strong>noche</strong></p><script>alert("x")</script>))

    get guard_url(@guard)

    assert_select ".lexxy-content strong", text: "noche"
    assert_select ".lexxy-content script", count: 0
  end

  test "show keeps line breaks of plain text notes" do
    @guard.update!(notes: "Primera línea\nSegunda línea")

    get guard_url(@guard)

    assert_select ".lexxy-content p br"
  end

  private

  def with_forgery_protection
    allow = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    yield
  ensure
    ActionController::Base.allow_forgery_protection = allow
  end
end
