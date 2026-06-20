# Product Catalog, Categories & Admin Management Feature

## Feature Goal
This feature implements category list fetching, product catalog querying, and comprehensive administrative CRUD (Create, Read, Update, Delete) management of products, categories, and image gallery carousels for the Nike Shoe shopping mobile application. 

It supports:
- **Category Tab Row**: Listing and filtering by categories.
- **Product Feed/Grid Screen & Search**: Search, pagination, pricing/sorting filters, and "See All Products" browse views.
- **Product Details & Image Carousel**: Fetching detailed product information and its image gallery.
- **Admin Management Panel**: Secure creation, modification, and deletion of products and categories, and addition of carousel gallery images.

---

## Files Created/Modified

- **Services**: [products.service.js](../src/features/products/products.service.js) (Added `createCategory`, `updateCategory`, `deleteCategory`, `createProduct`, `updateProduct`, `deleteProduct`, and `addProductImage` helper services)
- **Controllers**: [products.controller.js](../src/features/products/products.controller.js) (Added corresponding handlers with `catchAsync` wrapper)
- **Routes**: [products.routes.js](../src/features/products/products.routes.js) (Added admin-restricted protected routes using `protect` and `restrictTo('admin')` middlewares)
- **Database Seeder**: [seed.js](../seed.js)
- **Server Core**: [server.js](../server.js)

---

## Technical Flow (Step-by-Step)

### A. Fetch Product Feed (With Search/Filtering/Sorting/Pagination)
1. Flutter client sends a request to `GET /api/products?search=Pegasus&page=1&limit=10&sort=price_desc`.
2. Router forwards to `productsController.getProducts`.
3. Controller triggers `productsService.getProducts` passing `req.query`.
4. Service structures a Sequelize query containing:
   - Price boundaries (`Op.gte` / `Op.lte`)
   - Category boundaries (`categoryId`)
   - Search conditions mapping to name/description like queries (`Op.like` with wildcard `%`)
   - Sort criteria (translating `price_desc` to `[['price', 'DESC']]`)
   - Offset/limit pagination offsets.
5. Returns total count, page calculation, and array of populated products with categories eager loaded.

### B. Fetch Product Detail & Image Gallery
1. Flutter client sends request to `GET /api/products/4` (using the product ID).
2. Controller processes request and calls `productsService.getProductById`.
3. Service queries the database, eager loading the product's associated `Category` and the `ProductImage` gallery list (gallery details carousel).
4. Returns detailed product details in a standard success JSON response.

### C. Admin CRUD Operations for Categories
1. **Create Category**: Admin posts to `POST /api/categories` with `{ "name": "Tennis", "iconUrl": "..." }`. The service verifies it does not duplicate an existing category.
2. **Update Category**: Admin puts to `PUT /api/categories/:id` with `{ "name": "New Name" }` to update the name/icon.
3. **Delete Category**: Admin sends `DELETE /api/categories/:id`. The service checks if there are active products mapped to this category. If yes, it throws a `400 Bad Request` to prevent orphaned products; otherwise, it destroys the record.

### D. Admin CRUD Operations for Products
1. **Create Product**: Admin posts to `POST /api/products`. The service validates required inputs (name, price, categoryId, colors, sizes, description, imageUrl, imagePublicId) and inserts the record.
2. **Update Product**: Admin puts to `PUT /api/products/:id` with updated attributes. The service performs partial updates.
3. **Delete Product**: Admin sends `DELETE /api/products/:id`. The product is removed from the database, cascading deletes to associated rows in `product_images` (gallery).

### E. Add Product Gallery Images (Admin only)
1. Admin posts to `POST /api/products/:id/gallery` with `{ "imageUrl": "...", "imagePublicId": "..." }`.
2. Service validates input parameters and creates a new `ProductImage` record linked to the specified `productId` for detail carousel rendering.

---

## How to Test / Verification

Start the server using `npm run dev` and test the catalog endpoints using the following queries:

### Public Product Catalog Endpoints

#### 1. Fetch Categories
```bash
curl -X GET http://localhost:3000/api/categories
```
*Expected Response:* Standard JSON envelope with a list of seeded categories.

#### 2. Fetch Paginated Products
```bash
curl -X GET http://localhost:3000/api/products?page=1&limit=4
```
*Expected Response:* Standard JSON containing products, total items count, and pagination status.

#### 3. Filter by Category
```bash
curl -X GET http://localhost:3000/api/products?categoryId=2
```

#### 4. Search Nike Products
```bash
curl -X GET http://localhost:3000/api/products?search=Dunk
```

#### 5. Fetch Single Product Detail
```bash
curl -X GET http://localhost:3000/api/products/1
```

---

### Protected Admin Management Endpoints
> [!IMPORTANT]
> The following admin endpoints require an authentication header containing a bearer JWT token of a user with `role === 'admin'`.

#### 1. Create a Category
```bash
curl -X POST http://localhost:3000/api/categories \
  -H "Authorization: Bearer ADMIN_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"name": "Tennis", "iconUrl": "https://res.cloudinary.com/example/tennis.png"}'
```

#### 2. Update a Category
```bash
curl -X PUT http://localhost:3000/api/categories/CATEGORY_ID \
  -H "Authorization: Bearer ADMIN_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"name": "Tennis Pro"}'
```

#### 3. Delete a Category
```bash
curl -X DELETE http://localhost:3000/api/categories/CATEGORY_ID \
  -H "Authorization: Bearer ADMIN_ACCESS_TOKEN"
```

#### 4. Create a Product
```bash
curl -X POST http://localhost:3000/api/products \
  -H "Authorization: Bearer ADMIN_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Nike Court Pro",
    "brand": "Nike",
    "price": 120.00,
    "categoryId": 1,
    "colors": "#FFFFFF,#000000",
    "sizes": "39,40,41,42",
    "description": "Premium tennis shoes.",
    "imageUrl": "https://res.cloudinary.com/example/court.png",
    "imagePublicId": "nike_shop/product/court_123"
  }'
```

#### 5. Update a Product
```bash
curl -X PUT http://localhost:3000/api/products/PRODUCT_ID \
  -H "Authorization: Bearer ADMIN_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"price": 125.00}'
```

#### 6. Delete a Product
```bash
curl -X DELETE http://localhost:3000/api/products/PRODUCT_ID \
  -H "Authorization: Bearer ADMIN_ACCESS_TOKEN"
```

#### 7. Add Product Gallery Image
```bash
curl -X POST http://localhost:3000/api/products/PRODUCT_ID/gallery \
  -H "Authorization: Bearer ADMIN_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "imageUrl": "https://res.cloudinary.com/example/court_gallery_1.png",
    "imagePublicId": "nike_shop/product/court_gallery_1"
  }'
```

