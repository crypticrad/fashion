import axios from "axios";
import { session } from "./session";
import { error } from "console";

export const api = axios.create({
  baseURL: import.meta.env.VITE_API_URL,
  headers: { "Content-Type": "application/json" },
});

api.interceptors.request.use((config) => {
  const token = session.getAccessToken();
  if (token) config.headers.Authorization = `Bearer ${token}`;
  return config;
});

api.interceptors.response.use(
  (res) => res,
  (error) => {
    const status = error.response?.status;
    const isAuthCall = error.config?.url?.startsWith("/auth");
    if ((status === 401 || status === 403) && !isAuthCall) {
      session.clear();
      if (window.location.pathname !== "/login") {
        window.location.href = "/login";
      }
    }
    return Promise.reject(error);
  },
);

export const getErrorMessage = (error: unknown): string => {
  if (axios.isAxiosError(error)) {
    const message = error.response?.data?.message;
    if (Array.isArray(message)) return message.join(",");
    if (typeof message === "string") return message;
    if (error.code === "ERR_NETWORK") return "Cannot reach the server";
  }
  return "Something went wrong.Please try again.";
};
