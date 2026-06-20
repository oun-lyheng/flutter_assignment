'use strict';
const { Model } = require('sequelize');

module.exports = (sequelize, DataTypes) => {
  class Product extends Model {
    static associate(models) {
      Product.belongsTo(models.Category, {
        foreignKey: 'categoryId',
        as: 'category',
        onDelete: 'RESTRICT'
      });
      Product.hasMany(models.ProductImage, {
        foreignKey: 'productId',
        as: 'gallery',
        onDelete: 'CASCADE'
      });
      Product.hasMany(models.Cart, {
        foreignKey: 'productId',
        as: 'cartItems',
        onDelete: 'CASCADE'
      });
      Product.hasMany(models.Wishlist, {
        foreignKey: 'productId',
        as: 'wishlists',
        onDelete: 'CASCADE'
      });
    }
  }

  Product.init({
    id: {
      type: DataTypes.INTEGER,
      primaryKey: true,
      autoIncrement: true,
      allowNull: false
    },
    name: {
      type: DataTypes.STRING(150),
      allowNull: false,
      validate: {
        notEmpty: { msg: 'Product name is required' }
      }
    },
    brand: {
      type: DataTypes.STRING(50),
      allowNull: false,
      defaultValue: 'Nike'
    },
    price: {
      type: DataTypes.DECIMAL(10, 2),
      allowNull: false,
      validate: {
        isDecimal: { msg: 'Price must be a valid number' },
        min: { args: [0], msg: 'Price cannot be negative' }
      }
    },
    rating: {
      type: DataTypes.FLOAT,
      defaultValue: 0.0
    },
    reviews: {
      type: DataTypes.INTEGER,
      defaultValue: 0
    },
    imageUrl: {
      type: DataTypes.STRING(500),
      allowNull: false
    },
    imagePublicId: {
      type: DataTypes.STRING(150),
      allowNull: false
    },
    categoryId: {
      type: DataTypes.INTEGER,
      allowNull: false
    },
    colors: {
      type: DataTypes.STRING(255),
      allowNull: false
    },
    sizes: {
      type: DataTypes.STRING(100),
      allowNull: false
    },
    description: {
      type: DataTypes.TEXT,
      allowNull: false
    }
  }, {
    sequelize,
    modelName: 'Product',
    tableName: 'products',
    timestamps: true
  });

  return Product;
};
