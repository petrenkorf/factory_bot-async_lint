module ModelMacros
  def define_model(name, columns = {}, &block)
    table_name = name.underscore.pluralize
    ActiveRecord::Base.connection.create_table(table_name) do |table|
      columns.each { |column, type| table.column(column, type) }
    end
    defined_tables << table_name

    model = Class.new(ActiveRecord::Base) { self.table_name = table_name }
    stub_const(name, model)
    model.class_eval(&block) if block
    model
  end

  def define_class(name, &block)
    stub_const(name, Class.new(&block))
  end

  def drop_defined_tables
    defined_tables.each do |table_name|
      ActiveRecord::Base.connection.drop_table(table_name, if_exists: true)
    end
  end

  private

  def defined_tables
    @defined_tables ||= []
  end
end
