const EMAIL_REGEX = /^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$/i;

export function validateEmail(value) {
  const email = String(value ?? '').trim();
  if (!email) return 'Ingresa tu correo electrónico.';
  if (!EMAIL_REGEX.test(email)) return 'Ingresa un correo electrónico válido.';
  return '';
}

export function validateDisplayName(value) {
  const name = String(value ?? '').trim();
  if (!name) return 'Ingresa un nombre para mostrar.';
  if (name.length < 2) return 'Debe tener al menos 2 caracteres.';
  if (name.length > 40) return 'Máximo 40 caracteres.';
  return '';
}

export function validateLoginPassword(value) {
  const password = String(value ?? '');
  if (!password) return 'Ingresa tu contraseña.';
  return '';
}

export function getPasswordStrength(value) {
  const password = String(value ?? '');
  if (!password) {
    return { level: 0, label: '', tone: '' };
  }

  let score = 0;
  if (password.length >= 8) score += 1;
  if (/[A-Za-z]/.test(password) && /\d/.test(password)) score += 1;
  if (password.length >= 12 || /[^A-Za-z0-9]/.test(password)) score += 1;

  if (password.length < 8 || score <= 1) {
    return { level: 1, label: 'Débil', tone: 'weak' };
  }
  if (score === 2) {
    return { level: 2, label: 'Media', tone: 'medium' };
  }
  return { level: 3, label: 'Fuerte', tone: 'strong' };
}

export function validateStrongPassword(value) {
  const password = String(value ?? '');
  if (!password) return 'Ingresa una contraseña.';
  if (password.length < 8) return 'Debe tener al menos 8 caracteres.';
  if (password.length > 72) return 'Máximo 72 caracteres.';
  if (!/[A-Za-z]/.test(password) || !/\d/.test(password)) {
    return 'Incluye al menos una letra y un número.';
  }
  return '';
}

export function validateConfirmPassword(value, password) {
  const confirm = String(value ?? '');
  if (!confirm) return 'Confirma tu contraseña.';
  if (confirm !== String(password ?? '')) return 'Las contraseñas no coinciden.';
  return '';
}

export function validateCardholderName(value) {
  const name = String(value ?? '').trim();
  if (name.length < 3) return 'Ingresa el nombre del titular (mínimo 3 caracteres).';
  return '';
}

export function validateCardNumber(value) {
  const digits = String(value ?? '').replace(/\D/g, '');
  if (digits !== '4242424242424242') {
    return 'Usa la tarjeta de prueba precargada (4242 4242 4242 4242).';
  }
  return '';
}

export function validateCardExpiry(value) {
  const raw = String(value ?? '').trim();
  if (!/^(0[1-9]|1[0-2])\/\d{2}$/.test(raw)) {
    return 'Usa formato MM/AA válido.';
  }
  const [mmStr, yyStr] = raw.split('/');
  const month = Number(mmStr);
  const year = 2000 + Number(yyStr);
  const now = new Date();
  const currentMonth = now.getMonth() + 1;
  const currentYear = now.getFullYear();
  if (year < currentYear || (year === currentYear && month < currentMonth)) {
    return 'La tarjeta está vencida.';
  }
  return '';
}

export function validateCardCvv(value) {
  const digits = String(value ?? '').trim();
  if (!/^\d{3,4}$/.test(digits)) {
    return 'Ingresa un CVV de 3 o 4 dígitos.';
  }
  return '';
}
