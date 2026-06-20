require('dotenv').config();

const express = require('express');
const cors = require('cors');
const morgan = require('morgan');
const http = require('http');
const { Server } = require('socket.io');
const jwt = require('jsonwebtoken');

const db = require("./src/models");
const authRouter = require('./src/features/auth/auth.routes');
const productsRouter = require('./src/features/products/products.routes');
const authCallbackRouter = require('./src/features/auth/auth.callback.routes');
const cartRouter = require('./src/features/cart/cart.routes');
const wishlistRouter = require('./src/features/wishlist/wishlist.routes');
const ordersRouter = require('./src/features/orders/orders.routes');
const notificationsRouter = require('./src/features/notifications/notifications.routes');
const uploadRouter = require('./src/features/upload/upload.routes');
const paymentRouter = require('./src/features/payment/payment.route');
const addressRouter = require('./src/features/address/address.routes');
const passport = require('passport');
const path = require('path');

const app = express();
const port = process.env.PORT || 3000;

// Create HTTP server for WebSocket integration
const server = http.createServer(app);

// Initialize Socket.io
const io = new Server(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST", "PATCH", "PUT", "DELETE"]
  }
});

// timezone date formatter
const getFormattedDate = () => {
  return new Intl.DateTimeFormat('en-US', {
    dateStyle: 'full',
    timeStyle: 'medium',
    timeZone: 'Asia/Phnom_Penh' // Matches Cambodia timezone
  }).format(new Date());
};

// Global Middlewares
app.use(cors());
app.use(morgan('dev'));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(passport.initialize());

// Socket.io JWT Authentication Middleware
io.use(async (socket, next) => {
  try {
    const token = socket.handshake.auth?.token || socket.handshake.query?.token;
    if (!token) {
      return next(new Error('Authentication error: Token is required'));
    }

    const cleanToken = token.startsWith('Bearer ') ? token.slice(7) : token;
    const decoded = jwt.verify(cleanToken, process.env.JWT_SECRET);

    const user = await db.User.findByPk(decoded.id);
    if (!user) {
      return next(new Error('Authentication error: User not found'));
    }

    socket.user = user;
    next();
  } catch (err) {
    return next(new Error('Authentication error: Invalid or expired token'));
  }
});

// Socket.io Connection & Event Handling (Presence Tracker)
io.on('connection', async (socket) => {
  const userId = socket.user.id;
  console.log(`🔌 User connected: ${socket.user.email} (ID: ${userId})`);

  try {
    // Mark user as online in DB
    await db.User.update({ isOnline: true }, { where: { id: userId } });
    console.log(`🟢 User ${userId} is now online`);
    
    // Broadcast status to clients
    io.emit('userPresence', { userId, isOnline: true });
  } catch (err) {
    console.error(`Failed to update online presence for user ${userId}:`, err);
  }

  socket.on('disconnect', async () => {
    console.log(`🔌 User disconnected: ${socket.user.email} (ID: ${userId})`);
    try {
      // Mark user as offline in DB
      await db.User.update({ isOnline: false }, { where: { id: userId } });
      console.log(`🔴 User ${userId} is now offline`);
      
      // Broadcast status to clients
      io.emit('userPresence', { userId, isOnline: false });
    } catch (err) {
      console.error(`Failed to clear online presence for user ${userId}:`, err);
    }
  });
});

// Root & Health Check Endpoints
app.get('/', (req, res) => {
  res.json({
    message: "Welcome to Nike Shop Backend API",
    date: getFormattedDate()
  });
});

app.get('/health', (req, res) => {
  res.json({
    status: "ok",
    message: "Backend is running good!",
    date: getFormattedDate()
  });
});

// ================
// API Routes Mounting
// ================
// Serve uploads statically
app.use('/public', express.static(path.join(__dirname, 'public')));

app.use('/api/auth', authRouter);
app.use('/api', productsRouter);
app.use('/api/cart', cartRouter);
app.use('/api/wishlist', wishlistRouter);
app.use('/api/orders', ordersRouter);
app.use('/api/notifications', notificationsRouter);
app.use('/api/upload', uploadRouter);
app.use('/api/payments', paymentRouter);
app.use('/api/addresses', addressRouter);
app.use('/', authCallbackRouter);

// Undefined Route Handler
app.use((req, res, next) => {
  res.status(404).json({
    status: 'fail',
    message: `Can't find ${req.originalUrl} on this server!`
  });
});

// Global Express Error Handler
app.use((err, req, res, next) => {
  const statusCode = err.statusCode || 500;
  const message = err.message || "Internal Server Error";

  // Handle Sequelize validation or unique constraint errors cleanly
  if (err.name === 'SequelizeUniqueConstraintError' || err.name === 'SequelizeValidationError') {
    return res.status(400).json({
      status: 'fail',
      message: err.errors?.[0]?.message || "Database validation failed"
    });
  }

  res.status(statusCode).json({
    status: statusCode >= 400 && statusCode < 500 ? "fail" : "error",
    message: message,
    ...(process.env.NODE_ENV === "development" && { stack: err.stack })
  });
});

// Verify Database Connection & Start Server
const startServer = async () => {
  try {
    await db.sequelize.authenticate();
    console.log("Connected to database successfully!");

    server.listen(port, () => {
      console.log(`Example app listening on port ${port}`);
    });
  } catch (error) {
    console.error("Failed to connect to database. Server not started:", error);
    process.exit(1);
  }
};

startServer();