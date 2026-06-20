'use strict';

const db = require('../../models');
const AppError = require('../../utils/appError');

/**
 * Fetch all categories
 */
exports.getCategories = async () => {
  return await db.Category.findAll({ order: [['name', 'ASC']] });
};

/**
 * Create a new product category (Admin only)
 */
exports.createCategory = async (name, iconUrl) => {
  if (!name) {
    throw new AppError('Category name is required', 400);
  }

  const existing = await db.Category.findOne({ where: { name } });
  if (existing) {
    throw new AppError('Category already exists', 400);
  }

  return await db.Category.create({ name, iconUrl });
};

/**
 * Update an existing category (Admin only)
 */
exports.updateCategory = async (id, name, iconUrl) => {
  const category = await db.Category.findByPk(id);
  if (!category) {
    throw new AppError('Category not found', 404);
  }

  if (name && name !== category.name) {
    const existing = await db.Category.findOne({ where: { name } });
    if (existing) {
      throw new AppError('Category name already exists', 400);
    }
    category.name = name;
  }

  if (iconUrl !== undefined) {
    category.iconUrl = iconUrl;
  }

  return await category.save();
};

/**
 * Delete a category (Admin only)
 */
exports.deleteCategory = async (id) => {
  const category = await db.Category.findByPk(id);
  if (!category) {
    throw new AppError('Category not found', 404);
  }

  // Count products associated with this category to prevent orphans/errors cleanly
  const productCount = await db.Product.count({ where: { categoryId: id } });
  if (productCount > 0) {
    throw new AppError('Cannot delete category because it has products associated with it', 400);
  }

  await category.destroy();
  return { message: 'Category deleted successfully' };
};

/**
 * Fetch products with filters, sorting, and pagination
 */
exports.getProducts = async (query) => {
  const { categoryId, brand, minPrice, maxPrice, search, sort, page = 1, limit = 10 } = query;
  const whereClause = {};

  if (categoryId) {
    whereClause.categoryId = categoryId;
  }
  if (brand) {
    whereClause.brand = brand;
  }
  if (minPrice !== undefined || maxPrice !== undefined) {
    whereClause.price = {};
    if (minPrice !== undefined && minPrice !== '') {
      whereClause.price[db.Sequelize.Op.gte] = parseFloat(minPrice);
    }
    if (maxPrice !== undefined && maxPrice !== '') {
      whereClause.price[db.Sequelize.Op.lte] = parseFloat(maxPrice);
    }
  }
  if (search && search.trim() !== '') {
    whereClause[db.Sequelize.Op.or] = [
      { name: { [db.Sequelize.Op.like]: `%${search}%` } },
      { description: { [db.Sequelize.Op.like]: `%${search}%` } }
    ];
  }

  // Sorting
  let orderClause = [['createdAt', 'DESC']]; // default sorting
  if (sort) {
    if (sort === 'price_asc') {
      orderClause = [['price', 'ASC']];
    } else if (sort === 'price_desc') {
      orderClause = [['price', 'DESC']];
    } else if (sort === 'rating_desc') {
      orderClause = [['rating', 'DESC']];
    } else if (sort === 'reviews_desc') {
      orderClause = [['reviews', 'DESC']];
    }
  }

  // Pagination
  const parsedPage = parseInt(page, 10) || 1;
  const parsedLimit = parseInt(limit, 10) || 10;
  const offset = (parsedPage - 1) * parsedLimit;

  const { count, rows } = await db.Product.findAndCountAll({
    where: whereClause,
    order: orderClause,
    offset,
    limit: parsedLimit,
    include: [
      {
        model: db.Category,
        as: 'category',
        attributes: ['id', 'name', 'iconUrl']
      }
    ]
  });

  return {
    totalItems: count,
    totalPages: Math.ceil(count / parsedLimit),
    currentPage: parsedPage,
    products: rows
  };
};

/**
 * Fetch a single product by ID, eager loading Category and ProductImages (gallery)
 */
exports.getProductById = async (id) => {
  const product = await db.Product.findByPk(id, {
    include: [
      {
        model: db.Category,
        as: 'category',
        attributes: ['id', 'name', 'iconUrl']
      },
      {
        model: db.ProductImage,
        as: 'gallery',
        attributes: ['id', 'imageUrl', 'imagePublicId']
      }
    ]
  });

  if (!product) {
    throw new AppError('Product not found', 404);
  }

  return product;
};

/**
 * Create a new product (Admin only)
 */
exports.createProduct = async (data) => {
  const { name, brand, price, categoryId, colors, sizes, description, imageUrl, imagePublicId } = data;

  if (!name || price === undefined || !categoryId || !colors || !sizes || !description || !imageUrl || !imagePublicId) {
    throw new AppError('Please fill all required product fields: name, price, categoryId, colors, sizes, description, imageUrl, imagePublicId', 400);
  }

  // Check if category exists
  const category = await db.Category.findByPk(categoryId);
  if (!category) {
    throw new AppError('Invalid category ID', 400);
  }

  return await db.Product.create({
    name,
    brand: brand || 'Nike',
    price,
    categoryId,
    colors,
    sizes,
    description,
    imageUrl,
    imagePublicId
  });
};

/**
 * Add a gallery image to a product (Admin only)
 */
exports.addProductImage = async (productId, imageUrl, imagePublicId) => {
  const product = await db.Product.findByPk(productId);
  if (!product) {
    throw new AppError('Product not found', 404);
  }

  if (!imageUrl || !imagePublicId) {
    throw new AppError('Please provide both imageUrl and imagePublicId', 400);
  }

  return await db.ProductImage.create({
    productId,
    imageUrl,
    imagePublicId
  });
};

/**
 * Update an existing product (Admin only)
 */
exports.updateProduct = async (id, data) => {
  const product = await db.Product.findByPk(id);
  if (!product) {
    throw new AppError('Product not found', 404);
  }

  const { name, brand, price, categoryId, colors, sizes, description, imageUrl, imagePublicId } = data;

  if (categoryId) {
    const category = await db.Category.findByPk(categoryId);
    if (!category) throw new AppError('Invalid category ID', 400);
    product.categoryId = categoryId;
  }

  if (name !== undefined) product.name = name;
  if (brand !== undefined) product.brand = brand;
  if (price !== undefined) product.price = price;
  if (colors !== undefined) product.colors = colors;
  if (sizes !== undefined) product.sizes = sizes;
  if (description !== undefined) product.description = description;
  if (imageUrl !== undefined) product.imageUrl = imageUrl;
  if (imagePublicId !== undefined) product.imagePublicId = imagePublicId;

  return await product.save();
};

/**
 * Delete a product and its gallery images (Admin only)
 */
exports.deleteProduct = async (id) => {
  const product = await db.Product.findByPk(id);
  if (!product) {
    throw new AppError('Product not found', 404);
  }

  // Gallery images will be cascade-deleted by DB association
  await product.destroy();
  return { message: 'Product deleted successfully' };
};
