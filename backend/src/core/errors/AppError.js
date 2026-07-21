export class AppError extends Error {
  constructor(message, statusCode = 500, code = 'INTERNAL_ERROR') {
    super(message);
    this.statusCode = statusCode;
    this.code = code;
    this.isOperational = true;
  }
}

export class NotFoundError extends AppError {
  constructor(message = 'Ressource introuvable') {
    super(message, 404, 'NOT_FOUND');
  }
}

export class ValidationError extends AppError {
  constructor(message = 'Données invalides', details = []) {
    super(message, 422, 'VALIDATION_ERROR');
    this.details = details;
  }
}

export class ForbiddenError extends AppError {
  constructor(message = 'Non autorisé') {
    super(message, 403, 'FORBIDDEN');
  }
}
