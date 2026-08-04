import { setAuthTokenGetter } from '@workspace/api-client-react';

const TOKEN_KEY = 'avatar360_token';

let currentToken: string | null = localStorage.getItem(TOKEN_KEY);

setAuthTokenGetter(() => currentToken);

export const authStore = {
  getToken: () => currentToken,
  setToken: (token: string) => {
    currentToken = token;
    localStorage.setItem(TOKEN_KEY, token);
  },
  clearToken: () => {
    currentToken = null;
    localStorage.removeItem(TOKEN_KEY);
  },
  isAuthenticated: () => !!currentToken,
};
