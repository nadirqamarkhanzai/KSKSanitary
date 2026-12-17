# API Documentation

Base URL: `http://localhost:5000/api`

## Public
- `GET /health`
- `POST /auth/register`
- `POST /auth/login`
- `GET /catalog/categories`
- `GET /catalog/brands`
- `GET /catalog/products`
- `GET /catalog/products/:id`
- `POST /wholesale/register`

## Authenticated
- `POST /cart/checkout`
- `GET /wholesale/account`
- `POST /rfq`

## Admin
- `GET /admin/dashboard`
- `PUT /admin/wholesale/:id/status`

Authenticated endpoints require:
`Authorization: Bearer <JWT>`
