# LimpioMarket
Marketplace local de Limpio, Paraguay.

## Fase 01
Ruby on Rails, PostgreSQL, Hotwire, Tailwind, Devise, Pundit, Active Storage, Sidekiq y Redis. Monolito modular. No desplegar ni contratar servicios sin aprobación.

El esquema inicial se define mediante migraciones; schema.rb debe generarse contra PostgreSQL. Los importes PYG son enteros. Cada pedido pertenece a un comercio; Checkout agrupa pedidos. El registro público solo crea compradores. La autorización comercial requiere membresía y comercio aprobado. No confiar en precios del cliente. No almacenar secretos en Git.

Estado: inicialización pendiente de validación ejecutable.
