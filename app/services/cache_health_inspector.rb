class CacheHealthInspector
  def call
    t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    key = "bugtrackr_health_probe_#{Process.pid}"
    Rails.cache.write(key, "ok", expires_in: 10.seconds)
    val = Rails.cache.read(key)
    latency_ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0) * 1000).round(2)

    {
      cache_store: Rails.cache.class.name,
      session_store: Rails.application.config.session_store.name,
      roundtrip_ok: val == "ok",
      latency_ms: latency_ms
    }
  end
end
