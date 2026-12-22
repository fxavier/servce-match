/**
 * Validação de password no registo, espelhando a política do realm
 * (`infra/keycloak/realm-servimatch.json` → `passwordPolicy`: `length(10)`,
 * `digits(1)`, `lowerCase(1)`, `upperCase(1)`, `specialChars(1)`,
 * `notUsername`, `notEmail`). Validar aqui primeiro evita um pedido à Admin
 * REST API destinado a falhar; a política real continua a ser imposta pelo
 * Keycloak (fonte de verdade). Uma recusa residual do IdP nunca chega ao
 * cliente: ver `registerCore` em `routes/auth.ts`.
 */
const MIN_LENGTH = 10;

export interface PasswordPolicyViolation {
  code: string;
  message: string;
}

export function validatePassword(password: string, email: string): PasswordPolicyViolation[] {
  const violations: PasswordPolicyViolation[] = [];

  if (password.length < MIN_LENGTH) {
    violations.push({
      code: 'password-too-short',
      message: `A password tem de ter pelo menos ${MIN_LENGTH} carateres.`,
    });
  }
  if (!/[0-9]/.test(password)) {
    violations.push({ code: 'password-missing-digit', message: 'A password tem de incluir pelo menos um número.' });
  }
  if (!/[a-z]/.test(password)) {
    violations.push({
      code: 'password-missing-lowercase',
      message: 'A password tem de incluir pelo menos uma letra minúscula.',
    });
  }
  if (!/[A-Z]/.test(password)) {
    violations.push({
      code: 'password-missing-uppercase',
      message: 'A password tem de incluir pelo menos uma letra maiúscula.',
    });
  }
  // Como o Keycloak: uma letra acentuada não conta como caráter especial.
  if (!/[^\p{L}\p{Nd}]/u.test(password)) {
    violations.push({
      code: 'password-missing-special',
      message: 'A password tem de incluir pelo menos um caráter especial.',
    });
  }

  const normalizedEmail = email.trim().toLowerCase();
  if (normalizedEmail.length > 0 && password.toLowerCase().includes(normalizedEmail)) {
    violations.push({ code: 'password-contains-email', message: 'A password não pode conter o email.' });
  }

  return violations;
}
