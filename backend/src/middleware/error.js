function notFound(req, res) {
  res.status(404).json({ success: false, message: "Route not found" });
}

function errorHandler(err, req, res, next) {
  if (res.headersSent) return next(err);
  const status = err.status || 500;
  if (process.env.NODE_ENV !== "test") console.error(err);
  res.status(status).json({
    success: false,
    message: status === 500 ? "Internal server error" : err.message,
  });
}

module.exports = { notFound, errorHandler };
