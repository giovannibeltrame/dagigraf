export const empresa = {
  nome: "Dagigraf",
  razaoSocial: "Ismael Cezar Beltrame - ME",
  cnpj: "15.615.696/0001-38",
  email: "ismael@dagigraf.com.br",
  telefoneFixo: { exibicao: "(41) 3022-5578", tel: "+554130225578" },
  whatsapp: { exibicao: "(41) 99634-2644", tel: "+5541996342644" },
  endereco: {
    linha1: "Rua Humberto Ciccarino, 1032 - Loja 03 - Boqueirão",
    linha2: "CEP 81670-210 - Curitiba/PR",
  },
};

export const whatsappUrl =
  `https://wa.me/${empresa.whatsapp.tel.slice(1)}?text=` +
  encodeURIComponent("Olá! Vim pelo site e quero um orçamento.");

export const rotas = {
  home: "/",
  produtos: "/produtos-e-servicos/",
  contato: "/fale-conosco/",
  privacidade: "/politica-de-privacidade/",
};

export const paginas = [
  { chave: "produtos", href: rotas.produtos, texto: "Produtos e serviços" },
  { chave: "contato", href: rotas.contato, texto: "Fale conosco" },
  {
    chave: "privacidade",
    href: rotas.privacidade,
    texto: "Política de Privacidade",
  },
] as const;

export type Pagina = (typeof paginas)[number]["chave"];

export const politicaAtualizadaEm = "02/12/2026";
