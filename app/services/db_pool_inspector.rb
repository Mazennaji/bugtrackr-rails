class DbPoolInspector
  def call
    pool = ActiveRecord::Base.connection_pool
    stat = pool.stat
    {
      adapter: ActiveRecord::Base.connection.adapter_name,
      size: stat[:size],
      connections: stat[:connections],
      busy: stat[:busy],
      dead: stat[:dead],
      idle: stat[:idle],
      waiting: stat[:waiting]
    }
  end
end
