module Api
  module V1
    # Today's open guard and its services, the pending services of other guards, or a search, like the HTML list.
    # Creating, editing and deleting follow the HTML controller and ServicePolicy.
    class ServicesController < BaseController
      SEARCH_FILTERS = ::ServicesController::SEARCH_FILTERS
      PER_PAGE = ::ServicesController::RESULTS_PER_PAGE

      def index
        @filters = params.permit(*SEARCH_FILTERS).to_h.transform_values(&:strip).compact_blank

        if @filters.any?
          set_search_results
        else
          @current_guard = Guard.includes(:vocal, :priest, :guardians).find_by(status: :open, due_date: Date.current)
          @services = @current_guard ? @current_guard.services.includes(:created_by, :health_facility).order(:position) : Service.none
          @pending_other_services = Service.pending
                                           .includes(:guard, :created_by, :health_facility)
                                           .where.not(guard: @current_guard)
                                           .joins(:guard)
                                           .order("guards.due_date DESC", :position)
        end
      end

      def show
        @service = Service.includes(:guard, :created_by, :health_facility).find(params.expect(:id))
      end

      def create
        @service = Service.new(service_params.merge(created_by: current_user))
        authorize @service

        if @service.save
          render :show, status: :created, location: api_v1_service_url(@service)
        else
          render_validation_errors
        end
      end

      def update
        @service = Service.find(params.expect(:id))
        authorize @service

        # Only vocals and super admins move a service to another guard, as in the HTML form.
        attributes = policy(@service).change_guard? ? service_params : service_params.except(:guard_id)
        if @service.update(attributes)
          render :show
        else
          render_validation_errors
        end
      end

      def destroy
        head :method_not_allowed

        # @service = Service.find(params.expect(:id))
        # authorize @service
        # @service.destroy!
        # head :no_content
      end

      private

      def service_params
        params.expect(service: ::ServicesController::PERMITTED_PARAMS)
      end

      def render_validation_errors
        render json: { errors: @service.errors.to_hash }, status: :unprocessable_entity
      end

      def set_search_results
        results = Service.search(@filters)
        @results_count = results.count
        @total_pages = [ (@results_count / PER_PAGE.to_f).ceil, 1 ].max
        @page = params[:page].to_i.clamp(1, @total_pages)
        @results = results.includes(:guard, :created_by, :health_facility)
                          .order(due_date: :desc, id: :desc)
                          .limit(PER_PAGE)
                          .offset((@page - 1) * PER_PAGE)
      end
    end
  end
end
