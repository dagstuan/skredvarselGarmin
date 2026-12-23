import { defineConfig, type Plugin } from "vite";
import { reactRouter } from "@react-router/dev/vite";
import tailwindcss from "@tailwindcss/vite";
import { imagetools } from "vite-imagetools";
import https from "https";
import { spawn } from "child_process";
import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));

// `pnpm preview` serves the build like the backend does (Program.cs,
// Helpers/PrerenderedPages.cs): a page path gets its prerendered
// <path>/index.html, and other paths without a file get the app shell. Vite's
// own fallback serves the root index.html, the Norwegian front page, for every
// path without a trailing slash, so React hydrated other routes over the front
// page's HTML (React error #418).
const servePagesLikeBackend = (): Plugin => ({
  name: "serve-pages-like-backend",
  configurePreviewServer(server) {
    const clientDir = path.resolve(__dirname, server.config.build.outDir);
    server.middlewares.use((req, _res, next) => {
      const url = new URL(req.url ?? "/", "http://localhost");
      const pathname = decodeURIComponent(url.pathname);
      const trimmed = pathname.replace(/\/+$/, "");
      const lastSegment = trimmed.slice(trimmed.lastIndexOf("/") + 1);
      if (
        (req.method === "GET" || req.method === "HEAD") &&
        !pathname.includes("..") &&
        !lastSegment.includes(".") &&
        !pathname.startsWith("/api/")
      ) {
        const page = `${trimmed}/index.html`;
        req.url =
          (fs.existsSync(path.join(clientDir, page))
            ? page
            : "/__spa-fallback.html") + url.search;
      }
      next();
    });
  },
});

// Get base folder for certificates.
const baseFolder =
  process.env.APPDATA !== undefined && process.env.APPDATA !== ""
    ? `${process.env.APPDATA}/ASP.NET/https`
    : `${process.env.HOME}/.aspnet/https`;

// Generate the certificate name using the NPM package name
const certificateName = process.env.npm_package_name;

// Define certificate filepath
const certFilePath = path.join(baseFolder, `${certificateName}.pem`);
// Define key filepath
const keyFilePath = path.join(baseFolder, `${certificateName}.key`);

// https://vitejs.dev/config/
export default defineConfig(async ({ isPreview }) => {
  // The preview server (`pnpm preview`, and React Router's prerendering, which
  // fetches the pages from it over plain HTTP) runs without a certificate; it
  // would otherwise take server.https.
  const useHttps = !isPreview;

  if (
    useHttps &&
    process.env.NODE_ENV !== "production" &&
    (!fs.existsSync(certFilePath) || !fs.existsSync(keyFilePath))
  ) {
    // Wait for the certificate to be generated
    await new Promise<void>((resolve) => {
      spawn(
        "dotnet",
        [
          "dev-certs",
          "https",
          "--export-path",
          certFilePath,
          "--format",
          "Pem",
          "--no-password",
        ],
        { stdio: "inherit" },
      ).on("exit", (code) => {
        resolve();
        if (code) {
          process.exit(code);
        }
      });
    });
  }

  return {
    plugins: [
      reactRouter(),
      tailwindcss(),
      imagetools(),
      servePagesLikeBackend(),
    ],
    resolve: {
      alias: {
        "@": path.resolve(__dirname, "./src"),
      },
    },
    build: {
      license: { fileName: "frontend-licenses.txt" },
    },
    server: {
      port: 5173,
      strictPort: true,
      https: useHttps
        ? {
            cert: certFilePath,
            key: keyFilePath,
          }
        : undefined,
      proxy: {
        "^/(vipps|google|facebook|logout|stripe|email).*": {
          target: "https://localhost:8080",
          changeOrigin: true,
          secure: false,
        },
        "^/create(VippsAgreement|StripeSubscription)": {
          target: "https://localhost:8080",
          changeOrigin: true,
          secure: false,
        },
        "^/api/.*": {
          target: "https://localhost:8080",
          changeOrigin: true,
          secure: false,
        },
      },
    },
  };
});
