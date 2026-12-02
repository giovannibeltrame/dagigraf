import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const dist = fileURLToPath(new URL("../dist/", import.meta.url));

const paginas = {
  "/": "Impressão e materiais gráficos com a cara da",
  "/produtos-e-servicos/": "Produtos e serviços",
  "/fale-conosco/": "Fale conosco",
  "/politica-de-privacidade/": "Política de Privacidade",
};

function arquivoDe(caminho) {
  return caminho.endsWith("/")
    ? join(dist, caminho, "index.html")
    : join(dist, caminho);
}

function ler(caminho) {
  return readFileSync(arquivoDe(caminho), "utf8");
}

function hrefs(html) {
  return [...html.matchAll(/\shref="([^"]*)"/g)].map((m) => m[1]);
}

test("each of the four pages is built with its heading", () => {
  for (const [caminho, h1] of Object.entries(paginas)) {
    const html = ler(caminho);
    const titulo = html.match(/<h1[^>]*>([\s\S]*?)<\/h1>/)?.[1] ?? "";
    assert.ok(
      titulo.replace(/<[^>]+>/g, "").includes(h1),
      `${caminho} h1: ${titulo}`,
    );
    assert.match(html, /<html lang="pt-BR">/);
    assert.match(html, /<meta name="description" content="[^"]{50,}"/);
  }
});

test("every internal link points to a built page and an existing anchor", () => {
  for (const caminho of Object.keys(paginas)) {
    for (const href of hrefs(ler(caminho))) {
      assert.notEqual(href, "#", `${caminho} has an empty link`);
      if (!href.startsWith("/") || href.startsWith("//")) continue;
      const [alvo, ancora] = href.split("#");
      assert.ok(existsSync(arquivoDe(alvo)), `${caminho} → ${href}`);
      if (ancora && alvo.endsWith("/")) {
        assert.match(
          ler(alvo),
          new RegExp(`id="${ancora}"`),
          `${caminho} → ${href}`,
        );
      }
    }
  }
});

test("pages load nothing from third-party hosts", () => {
  for (const caminho of Object.keys(paginas)) {
    const html = ler(caminho);
    const externos = [...html.matchAll(/\s(?:src|href)="(https?:[^"]*)"/g)]
      .map((m) => m[1])
      .filter((u) => !u.startsWith("https://wa.me/"))
      .filter((u) => !u.startsWith("https://dagigraf.com.br/"));
    assert.deepEqual(externos, [], caminho);
    assert.doesNotMatch(html, /fonts\.(googleapis|gstatic)\.com/);
  }
});

test("WhatsApp links open with the ready message", () => {
  const html = ler("/");
  const link = hrefs(html).find((h) => h.startsWith("https://wa.me/"));
  const url = new URL(link.replaceAll("&amp;", "&"));
  assert.equal(url.pathname, "/5541996342644");
  assert.equal(
    url.searchParams.get("text"),
    "Olá! Vim pelo site e quero um orçamento.",
  );
});

test("every WhatsApp link opens in a new tab", () => {
  let total = 0;
  for (const caminho of Object.keys(paginas)) {
    const links = [
      ...ler(caminho).matchAll(/<a [^>]*href="https:\/\/wa\.me\/[^>]*>/g),
    ];
    total += links.length;
    for (const [tag] of links) {
      assert.match(tag, /target="_blank"/, `${caminho}: ${tag}`);
      assert.match(tag, /rel="noopener"/, `${caminho}: ${tag}`);
    }
  }
  assert.ok(total > 0);
});

test("contact form posts the fields contato.php reads", () => {
  const html = ler("/fale-conosco/");
  assert.match(html, /<form [^>]*action="\/contato\.php" method="post"/);
  const php = readFileSync(join(dist, "contato.php"), "utf8");
  for (const nome of [
    "nome",
    "telefone",
    "email",
    "tipo",
    "mensagem",
    "armadilha",
    "tempo",
  ]) {
    assert.match(html, new RegExp(`name="${nome}"`), `form field ${nome}`);
    assert.match(php, new RegExp(`'${nome}'`), `php reads ${nome}`);
  }
});

test("form limits and choices match what contato.php accepts", () => {
  const html = ler("/fale-conosco/");
  const php = readFileSync(join(dist, "contato.php"), "utf8");
  const tipos = [
    ...php.match(/const TIPOS = \[([^\]]*)\]/)[1].matchAll(/'([^']*)'/g),
  ].map((m) => m[1]);
  const select = html.match(/<select[^>]*name="tipo"[\s\S]*?<\/select>/)[0];
  const opcoes = [...select.matchAll(/<option[^>]*>([^<]*)<\/option>/g)]
    .map((m) => m[1])
    .filter(Boolean)
    .filter((t) => t !== "Selecione");
  assert.deepEqual(opcoes, tipos);
  for (const [nome, limite] of php
    .matchAll(/campo\('(nome|telefone|email)', (\d+)\)/g)
    .map((m) => [m[1], m[2]])) {
    assert.match(
      html,
      new RegExp(`name="${nome}"[^>]*maxlength="${limite}"`),
      nome,
    );
  }
  const limiteMensagem = php.match(/, 0, (\d+)\)\)/)[1];
  assert.match(
    html,
    new RegExp(`name="mensagem"[^>]*maxlength="${limiteMensagem}"`),
  );
});

test("each anchor contato.php redirects to is a status message", () => {
  const html = ler("/fale-conosco/");
  for (const estado of ["enviado", "invalido", "erro"]) {
    assert.match(html, new RegExp(`id="${estado}" class="status`), estado);
  }
});

test(".htaccess forces HTTPS, drops www and redirects the old privacy URL", () => {
  const htaccess = readFileSync(join(dist, ".htaccess"), "utf8");
  assert.match(
    htaccess,
    /RewriteCond %\{HTTP_HOST\} \^www\\\.\(\.\+\)\$ \[NC\]/,
  );
  assert.match(
    htaccess,
    /RewriteRule \^ https:\/\/%1%\{REQUEST_URI\} \[L,R=301\]/,
  );
  assert.match(htaccess, /RewriteCond %\{HTTPS\} off/);
  assert.match(
    htaccess,
    /RewriteRule \^privacy-policy\/\?\$ \/politica-de-privacidade\/ \[L,R=301\]/,
  );
  assert.match(htaccess, /ErrorDocument 404 \/404\.html/);
  assert.ok(existsSync(join(dist, "404.html")));
});

test("privacy policy has no unfilled placeholder", () => {
  const html = ler("/politica-de-privacidade/");
  assert.doesNotMatch(html, /\[data da publicação\]/);
  assert.match(html, /Última atualização: \d{2}\/\d{2}\/\d{4}/);
});
