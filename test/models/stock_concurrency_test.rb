require "test_helper"
class StockConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false
  test "only one buyer gets last unit" do
    tag = SecureRandom.hex(8)
    users = 2.times.map { |i| User.create!(email: "#{tag}-#{i}@example.test", password: "password123") }
    store = Store.create!(name: tag, status: :approved)
    category = Category.create!(name: tag)
    product = store.products.create!(name: tag, category: category, active: true)
    variant = product.product_variants.create!(sku: tag, price_pyg: 1000, stock: 1)
    ready, go = Queue.new, Queue.new
    threads = users.map do |user|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          go.pop
          begin
            CheckoutCreator.call(user: user, items: [{variant_id: variant.id, quantity: 1}])
            :success
          rescue CheckoutCreator::InvalidPurchase
            :rejected
          end
        end
      end
    end
    2.times { ready.pop }
    2.times { go << true }
    assert_equal [:rejected, :success], threads.map(&:value).sort
    assert_equal 0, variant.reload.stock
  ensure
    if users
      ids = Checkout.where(user_id: users.map(&:id)).pluck(:id)
      orders = Order.where(checkout_id: ids)
      OrderItem.where(order_id: orders.select(:id)).delete_all
      orders.delete_all
      Checkout.where(id: ids).delete_all
      User.where(id: users.map(&:id)).delete_all
    end
    variant&.destroy!
    product&.destroy!
    store&.destroy!
    category&.destroy!
  end
end
