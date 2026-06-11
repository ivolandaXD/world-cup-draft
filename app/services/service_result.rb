ServiceResult = Struct.new(:success?, :record, :error, keyword_init: true) do
  def self.success(record)
    new(success?: true, record: record, error: nil)
  end

  def self.failure(error, record: nil)
    new(success?: false, record: record, error: error)
  end
end
