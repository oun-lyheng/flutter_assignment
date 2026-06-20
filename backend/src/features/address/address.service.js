'use strict';

const db = require('../../models');
const AppError = require('../../utils/appError');

/**
 * Get all addresses for a user
 */
exports.getAddresses = async (userId) => {
  return await db.Address.findAll({
    where: { userId },
    order: [
      ['isDefault', 'DESC'],
      ['createdAt', 'DESC']
    ]
  });
};

/**
 * Create a new address for a user
 */
exports.createAddress = async (userId, data) => {
  const { title, addressLine, latitude, longitude, isDefault } = data;

  if (!addressLine || latitude === undefined || longitude === undefined) {
    throw new AppError('Address line, latitude, and longitude are required', 400);
  }

  // If this is the first address, force it to be default
  const addressCount = await db.Address.count({ where: { userId } });
  const shouldBeDefault = addressCount === 0 ? true : !!isDefault;

  // If setting this new address as default, unset other defaults
  if (shouldBeDefault) {
    await db.Address.update({ isDefault: false }, { where: { userId } });
  }

  return await db.Address.create({
    userId,
    title: title || 'Home',
    addressLine,
    latitude,
    longitude,
    isDefault: shouldBeDefault
  });
};

/**
 * Delete an address
 */
exports.deleteAddress = async (userId, addressId) => {
  const address = await db.Address.findOne({
    where: { id: addressId, userId }
  });

  if (!address) {
    throw new AppError('Address not found', 404);
  }

  const wasDefault = address.isDefault;
  await address.destroy();

  // If we deleted the default address, set another address as default (if any exist)
  if (wasDefault) {
    const nextAddress = await db.Address.findOne({
      where: { userId },
      order: [['createdAt', 'DESC']]
    });
    if (nextAddress) {
      nextAddress.isDefault = true;
      await nextAddress.save();
    }
  }

  return { message: 'Address deleted successfully' };
};

/**
 * Set an address as default
 */
exports.setDefaultAddress = async (userId, addressId) => {
  const address = await db.Address.findOne({
    where: { id: addressId, userId }
  });

  if (!address) {
    throw new AppError('Address not found', 404);
  }

  // Set all user addresses to not default
  await db.Address.update({ isDefault: false }, { where: { userId } });

  // Set this address to default
  address.isDefault = true;
  await address.save();

  return address;
};
