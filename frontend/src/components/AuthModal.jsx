import { useEffect, useRef, useState } from 'react';
import { Eye, EyeOff, X } from 'lucide-react';
import { authRequest, setSessionToken } from '../services/api.js';
import {
  getPasswordStrength,
  validateConfirmPassword,
  validateDisplayName,
  validateEmail,
  validateLoginPassword,
  validateStrongPassword,
} from '../utils/validators.js';

export default function AuthModal({ user, onClose, onAuthenticated, onSignOut }) {
  const [mode, setMode] = useState('login');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [displayName, setDisplayName] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [showConfirm, setShowConfirm] = useState(false);
  const [fieldErrors, setFieldErrors] = useState({});
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  const googleButtonRef = useRef(null);
  const [googleClientId, setGoogleClientId] = useState(import.meta.env.VITE_GOOGLE_CLIENT_ID || '');

  useEffect(() => {
    if (googleClientId) return;
    authRequest('/config')
      .then(data => { if (data?.googleClientId) setGoogleClientId(data.googleClientId); })
      .catch(() => {});
  }, [googleClientId]);

  useEffect(() => {
    if (user || !googleClientId || !googleButtonRef.current) return;
    let cancelled = false;
    const initializeGoogle = () => {
      if (cancelled || !window.google?.accounts?.id || !googleButtonRef.current) return;
      window.google.accounts.id.initialize({
        client_id: googleClientId,
        callback: async response => {
          setBusy(true);
          setError('');
          try {
            const result = await authRequest('/google', { method: 'POST', body: { idToken: response.credential } });
            setSessionToken(result.token);
            onAuthenticated(result.user);
            onClose();
          } catch (requestError) {
            setError(requestError.message);
          } finally {
            setBusy(false);
          }
        },
      });
      window.google.accounts.id.renderButton(googleButtonRef.current, {
        theme: 'filled_black',
        size: 'large',
        shape: 'rectangular',
        text: 'continue_with',
        width: 350,
        logo_alignment: 'left',
      });
    };
    const existing = document.querySelector('script[data-google-identity]');
    if (window.google?.accounts?.id) initializeGoogle();
    else if (existing) existing.addEventListener('load', initializeGoogle, { once: true });
    else {
      const script = document.createElement('script');
      script.src = 'https://accounts.google.com/gsi/client';
      script.async = true;
      script.defer = true;
      script.dataset.googleIdentity = 'true';
      script.addEventListener('load', initializeGoogle, { once: true });
      document.head.appendChild(script);
    }
    return () => {
      cancelled = true;
      existing?.removeEventListener('load', initializeGoogle);
    };
  }, [user, googleClientId]);

  function validateField(field, nextValues = {}) {
    const nextEmail = nextValues.email ?? email;
    const nextPassword = nextValues.password ?? password;
    const nextConfirm = nextValues.confirmPassword ?? confirmPassword;
    const nextName = nextValues.displayName ?? displayName;

    switch (field) {
      case 'displayName':
        return mode === 'register' ? validateDisplayName(nextName) : '';
      case 'email':
        return validateEmail(nextEmail);
      case 'password':
        return mode === 'register' ? validateStrongPassword(nextPassword) : validateLoginPassword(nextPassword);
      case 'confirmPassword':
        return mode === 'register' ? validateConfirmPassword(nextConfirm, nextPassword) : '';
      default:
        return '';
    }
  }

  function handleBlur(field) {
    const message = validateField(field);
    setFieldErrors(current => ({ ...current, [field]: message }));
  }

  function switchMode() {
    setError('');
    setFieldErrors({});
    setConfirmPassword('');
    setShowPassword(false);
    setShowConfirm(false);
    setMode(current => (current === 'login' ? 'register' : 'login'));
  }

  async function submit(event) {
    event.preventDefault();
    const nextErrors = {
      email: validateField('email'),
      password: validateField('password'),
      ...(mode === 'register'
        ? {
            displayName: validateField('displayName'),
            confirmPassword: validateField('confirmPassword'),
          }
        : {}),
    };
    setFieldErrors(nextErrors);
    if (Object.values(nextErrors).some(Boolean)) return;

    setBusy(true);
    setError('');
    try {
      const result = await authRequest(mode === 'login' ? '/login' : '/register', {
        method: 'POST',
        body: mode === 'login'
          ? { email: email.trim(), password }
          : { email: email.trim(), password, displayName: displayName.trim() },
      });
      setSessionToken(result.token);
      onAuthenticated(result.user);
      onClose();
    } catch (requestError) {
      setError(
        requestError instanceof TypeError && requestError.message === 'Failed to fetch'
          ? 'No se pudo conectar con CIN SEVEN. Confirma que MySQL y el backend estén iniciados e inténtalo de nuevo.'
          : requestError.message,
      );
    } finally {
      setBusy(false);
    }
  }

  const strength = mode === 'register' ? getPasswordStrength(password) : { level: 0, label: '', tone: '' };

  return (
    <div className="modal-backdrop" onClick={onClose}>
      <section className="auth-modal" onClick={event => event.stopPropagation()}>
        <button className="close-button" onClick={onClose} aria-label="Cerrar"><X /></button>
        <span className="eyebrow">CIN SEVEN · TU CUENTA</span>
        {user ? (
          <>
            <h2>Hola, {user.profile?.displayName || 'cineasta'}.</h2>
            <p className="auth-copy">Sesión iniciada como {user.email}</p>
            <button className="button button-secondary" onClick={onSignOut}>Cerrar sesión</button>
          </>
        ) : (
          <>
            <h2>{mode === 'login' ? 'Qué bueno verte.' : 'Crea tu cuenta.'}</h2>
            <p className="auth-copy">Guarda tus películas favoritas y vuelve a encontrarlas.</p>
            <form onSubmit={submit} className="auth-form" noValidate>
              {mode === 'register' && (
                <label>
                  Nombre del perfil
                  <input
                    className={fieldErrors.displayName ? 'has-error' : ''}
                    maxLength={40}
                    value={displayName}
                    onChange={event => {
                      const next = event.target.value;
                      setDisplayName(next);
                      if (fieldErrors.displayName) {
                        setFieldErrors(current => ({ ...current, displayName: validateDisplayName(next) }));
                      }
                    }}
                    onBlur={() => handleBlur('displayName')}
                    autoComplete="nickname"
                    placeholder="Ej. Ana López"
                  />
                  {fieldErrors.displayName && <span className="field-error" role="alert">{fieldErrors.displayName}</span>}
                </label>
              )}

              <label>
                Correo electrónico
                <input
                  type="email"
                  className={fieldErrors.email ? 'has-error' : ''}
                  maxLength={254}
                  value={email}
                  onChange={event => {
                    const next = event.target.value;
                    setEmail(next);
                    if (fieldErrors.email) {
                      setFieldErrors(current => ({ ...current, email: validateEmail(next) }));
                    }
                  }}
                  onBlur={() => handleBlur('email')}
                  autoComplete="email"
                  placeholder="tucorreo@ejemplo.com"
                />
                {fieldErrors.email && <span className="field-error" role="alert">{fieldErrors.email}</span>}
              </label>

              <label>
                Contraseña
                <div className="password-input-wrap">
                  <input
                    type={showPassword ? 'text' : 'password'}
                    className={fieldErrors.password ? 'has-error' : ''}
                    maxLength={72}
                    value={password}
                    onChange={event => {
                      const next = event.target.value;
                      setPassword(next);
                      if (fieldErrors.password || (mode === 'register' && fieldErrors.confirmPassword)) {
                        setFieldErrors(current => ({
                          ...current,
                          password: fieldErrors.password
                            ? (mode === 'register' ? validateStrongPassword(next) : validateLoginPassword(next))
                            : current.password,
                          confirmPassword: mode === 'register' && fieldErrors.confirmPassword
                            ? validateConfirmPassword(confirmPassword, next)
                            : current.confirmPassword,
                        }));
                      }
                    }}
                    onBlur={() => handleBlur('password')}
                    autoComplete={mode === 'register' ? 'new-password' : 'current-password'}
                    placeholder={mode === 'register' ? 'Mínimo 8 caracteres, letra y número' : 'Tu contraseña'}
                  />
                  <button
                    type="button"
                    className="password-toggle-btn"
                    onClick={() => setShowPassword(value => !value)}
                    aria-label={showPassword ? 'Ocultar contraseña' : 'Mostrar contraseña'}
                    aria-pressed={showPassword}
                  >
                    {showPassword ? <EyeOff size={16} /> : <Eye size={16} />}
                  </button>
                </div>
                {mode === 'register' && strength.level > 0 && (
                  <div className={`password-strength ${strength.tone}`} aria-live="polite">
                    <div className="password-strength-track">
                      <span className={strength.level >= 1 ? 'active' : ''} />
                      <span className={strength.level >= 2 ? 'active' : ''} />
                      <span className={strength.level >= 3 ? 'active' : ''} />
                    </div>
                    <small>Seguridad: {strength.label}</small>
                  </div>
                )}
                {fieldErrors.password && <span className="field-error" role="alert">{fieldErrors.password}</span>}
              </label>

              {mode === 'register' && (
                <label>
                  Confirmar contraseña
                  <div className="password-input-wrap">
                    <input
                      type={showConfirm ? 'text' : 'password'}
                      className={fieldErrors.confirmPassword ? 'has-error' : ''}
                      maxLength={72}
                      value={confirmPassword}
                      onChange={event => {
                        const next = event.target.value;
                        setConfirmPassword(next);
                        if (fieldErrors.confirmPassword) {
                          setFieldErrors(current => ({ ...current, confirmPassword: validateConfirmPassword(next, password) }));
                        }
                      }}
                      onBlur={() => handleBlur('confirmPassword')}
                      autoComplete="new-password"
                      placeholder="Repite tu contraseña"
                    />
                    <button
                      type="button"
                      className="password-toggle-btn"
                      onClick={() => setShowConfirm(value => !value)}
                      aria-label={showConfirm ? 'Ocultar confirmación' : 'Mostrar confirmación'}
                      aria-pressed={showConfirm}
                    >
                      {showConfirm ? <EyeOff size={16} /> : <Eye size={16} />}
                    </button>
                  </div>
                  {fieldErrors.confirmPassword && <span className="field-error" role="alert">{fieldErrors.confirmPassword}</span>}
                </label>
              )}

              {error && <p className="inline-error" role="alert">{error}</p>}
              <button className="button button-primary auth-submit" disabled={busy}>
                {busy ? 'Un momento…' : mode === 'login' ? 'Iniciar sesión' : 'Crear cuenta'}
              </button>
            </form>

            {googleClientId ? (
              <>
                <div className="auth-divider"><span>o</span></div>
                <div className="google-auth-button" ref={googleButtonRef} aria-label="Continuar con Google" />
              </>
            ) : (
              <p className="google-auth-pending">Acceso con Google disponible al completar su configuración.</p>
            )}

            <button className="auth-switch" type="button" onClick={switchMode}>
              {mode === 'login' ? '¿No tienes cuenta? Crear una' : '¿Ya tienes cuenta? Inicia sesión'}
            </button>
          </>
        )}
      </section>
    </div>
  );
}
