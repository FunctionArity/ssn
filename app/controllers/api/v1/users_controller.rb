# frozen_string_literal: true

# The signed-in user and the sede they're working in.
module Api
  module V1
    class UsersController < BaseController
      def index
        @users = User.order(:last_name, :first_name)
      end

      def roles
        @users = case params[:role]
                 when "guardians" then User.guardians
                 when "vocals" then User.vocals
                 when "priests" then User.priests
                 else User.none
                 end
        render "api/v1/users/index", formats: [ :json ]
      end

      def show
        @user = User.find(params[:id])
      end
    end
  end
end
