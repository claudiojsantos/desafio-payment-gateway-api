# frozen_string_literal: true

module Api
  module V1
    class PlansController < BaseController
      # GET /api/v1/plans
      # Query params: cursor, limit, active (optional filter)
      def index
        plans = scoped(Plan).order(created_at: :desc)

        active_filter = params[:active].nil? ? true : ActiveModel::Type::Boolean.new.cast(params[:active])
        plans = plans.where(active: active_filter) unless params[:active].nil?

        render_paginated(plans, serializer: PlanSerializer)
      end

      # GET /api/v1/plans/:id
      def show
        plan = find_plan

        render_success(plan, serializer: PlanSerializer)
      end

      private

      def find_plan
        @find_plan ||= scoped(Plan).find(params[:id])
      end
    end
  end
end
