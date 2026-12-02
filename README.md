# dagigraf.com.br

Static site for Dagigraf, built with Astro and served from `public_html` on Hostinger. The contact form posts to `contato.php`, which emails ismael@dagigraf.com.br through the host's `mail()`.

## Develop

Tools come from `mise.toml` (Node 26, pnpm).

```sh
mise install
pnpm install
pnpm dev
```

## Check

```sh
pnpm lint       # astro check + prettier
pnpm test       # builds, then tests the built pages
pnpm test:php   # runs contato.php in a php:8.3 container (needs Docker)
```

## Edit content

- Products and the three groups: `src/data/produtos.ts`.
- Phones, address, CNPJ, WhatsApp message, privacy-policy date: `src/site.ts`.

## Deploy

`pnpm build` writes the whole site to `dist/`, including `contato.php`, `.htaccess`, `robots.txt` and `favicon.png`. Upload the contents of `dist/` to `public_html`. The cutover steps are in issue #1.
