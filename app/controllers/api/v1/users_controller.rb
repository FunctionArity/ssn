# frozen_string_literal: true

# The signed-in user and the sede they're working in.
module Api
  module V1
    class UsersController < BaseController

      def index
        @users = User.order(:last_name, :first_name)
      end

      def roles
        @users = User.public_send(params[:role])
        render "api/v1/users/index", formats: [:json]
      end

      def show
        @user = User.find(params[:id])
      end

    end
  end
end
