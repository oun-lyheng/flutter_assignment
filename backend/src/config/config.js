require('dotenv').config();

module.exports = {
  "production": {
    "username": process.env.DB_USERNAME,
    "password": process.env.DB_PASSWORD,
    "database": process.env.DB_NAME,
    "host": process.env.DB_HOST,
    "port": process.env.DB_PORT,  
    "dialect": "mysql", // <-- Add this line
    "dialectOptions": (process.env.DB_SSL === 'true' || process.env.DB_SSL === 'REQUIRED') ? {                    
      "ssl": {
        "require": true,
        "rejectUnauthorized": false
      }
    } : {},
    logging: false,
    pool: {
      max: 30,
      min: 5,
      acquire: 5000,
      idle: 10000
    }
  },
  "development": {
    "username": process.env.DB_USERNAME,
    "password": process.env.DB_PASSWORD,
    "database": process.env.DB_NAME,
    "host": process.env.DB_HOST,
    "port": process.env.DB_PORT,  
    "dialect": "mysql", // <-- Add this line
    "dialectOptions": (process.env.DB_SSL === 'true' || process.env.DB_SSL === 'REQUIRED') ? {                    
      "ssl": {
        "require": true,
        "rejectUnauthorized": false
      }
    } : {},
    logging: false,
    pool: {
      max: 30,
      min: 5,
      acquire: 5000,
      idle: 10000
    }
  }
}
