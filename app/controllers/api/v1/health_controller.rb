class Api::V1::HealthController < ApplicationController
  skip_before_action :authenticate_user!, raise: false

  def show
    t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    db_ok = ActiveRecord::Base.connection.active?
    latency_ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0) * 1000).round(2)
    render json: {
      status: db_ok ? "ok" : "degraded",
      database: db_ok ? "connected" : "error",
      db_latency_ms: latency_ms,
      timestamp: Time.current.iso8601
    }
  end
end
