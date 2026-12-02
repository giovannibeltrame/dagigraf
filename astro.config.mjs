import { defineConfig } from "astro/config";

export default defineConfig({
  site: "https://dagigraf.com.br",
  trailingSlash: "always",
  build: { format: "directory" },
});
