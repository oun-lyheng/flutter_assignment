# Separated Image Upload Feature (with Cloudinary Integration)

## Feature Goal
This feature implements separated file uploads for the Nike Shoe shopping mobile application (Flutter). It ensures user profile avatars are uploaded to Cloudinary under the `nike_shop/profile` folder, while product catalog images are saved strictly under the `nike_shop/product` folder. It uses memory storage to process uploads directly from binary buffers, preventing temporary disk clutter.

---

## Files Created/Modified

- **Configuration**: [cloudinary.js](../src/config/cloudinary.js) [NEW]
- **Utility**: [uploadImage.js](../src/utils/uploadImage.js) [NEW]
- **Middleware**: [upload.middleware.js](../src/features/upload/upload.middleware.js)
- **Controllers**: [upload.controller.js](../src/features/upload/upload.controller.js)
- **Routes**: [upload.routes.js](../src/features/upload/upload.routes.js)
- **Server Core**: [server.js](../server.js)

---

## Technical Flow (Step-by-Step)

### A. Upload Profile Avatar (User Role)
1. Flutter client sends `POST /api/upload/profile` containing file in field name `image` (multipart/form-data).
2. The route verifies authentication via the `protect` middleware.
3. The request hits Multer middleware configured for **memory storage** (`multer.memoryStorage()`), converting the incoming file stream directly into a memory buffer (`req.file.buffer`).
4. The controller `uploadProfileImage` calls `uploadBufferImageToCloudinary` from [uploadImage.js](../src/utils/uploadImage.js) to upload the buffer directly to Cloudinary under the `nike_shop/profile` folder.
5. The API responds with the absolute secure Cloudinary HTTPS URL (e.g., `https://res.cloudinary.com/...`).
6. Flutter client receives this URL and updates their profile picture via `PATCH /api/auth/profile`.

### B. Upload Product Image (Admin Role Only)
1. Admin client sends `POST /api/upload/product` containing file in field name `image`.
2. The route verifies authentication and ensures `role === 'admin'` via the `restrictTo('admin')` middleware.
3. Multer memory storage parses the file buffer.
4. The controller `uploadProductImage` uploads the buffer to Cloudinary under the `nike_shop/product` folder and returns the absolute secure Cloudinary HTTPS URL.

---

## How to Test / Verification

Start the backend server (`npm run dev`) and test using cURL:

### 1. Upload Profile Picture (User/Admin Role)
```bash
curl -X POST http://127.0.0.1:3000/api/upload/profile \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN" \
  -F "image=@/path/to/your/avatar.jpg"
```
*Expected Response:* A success response containing the Cloudinary secure URL and public filename:
```json
{
  "status": "success",
  "message": "Profile image uploaded successfully",
  "data": {
    "url": "https://res.cloudinary.com/dgmoie8ei/image/upload/v1718270001/nike_shop/profile/profile-12345.jpg",
    "filename": "nike_shop/profile/profile-12345"
  }
}
```

### 2. Upload Product Image (Admin Role Only)
```bash
curl -X POST http://127.0.0.1:3000/api/upload/product \
  -H "Authorization: Bearer ADMIN_ACCESS_TOKEN" \
  -F "image=@/path/to/your/product_shoe.jpg"
```
*Expected Response:*
```json
{
  "status": "success",
  "message": "Product image uploaded successfully",
  "data": {
    "url": "https://res.cloudinary.com/dgmoie8ei/image/upload/v1718270001/nike_shop/product/product-67890.jpg",
    "filename": "nike_shop/product/product-67890"
  }
}
```
