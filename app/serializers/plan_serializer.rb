# frozen_string_literal: true

class PlanSerializer
  attr_reader :plan

  def initialize(plan)
    @plan = plan
  end

  def as_json(_options = {})
    {
      id: plan.id,
      code: plan.code,
      amount_cents: plan.amount_cents,
      interval: plan.interval,
      active: plan.active,
      version: plan.version,
      metadata: plan.metadata,
      created_at: plan.created_at&.iso8601,
      updated_at: plan.updated_at&.iso8601
    }
  end

  def self.collection(plans)
    plans.map { |plan| new(plan).as_json }
  end
end
