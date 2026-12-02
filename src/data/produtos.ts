export type Grupo = {
  id: "impressao" | "materiais-graficos" | "papelaria";
  nome: string;
  frase: string;
  resumo: string;
  itens: string[];
};

export const grupos: Grupo[] = [
  {
    id: "impressao",
    nome: "Impressão",
    frase:
      "Impressos para divulgar sua empresa e para o dia a dia do seu negócio.",
    resumo:
      "Cartões de visita, folhetos, panfletos, cartazes, banners e comandas.",
    itens: [
      "Cartões de visita",
      "Folhetos",
      "Panfletos",
      "Cartazes",
      "Banners",
      "Comandas de pagamento",
    ],
  },
  {
    id: "materiais-graficos",
    nome: "Materiais gráficos",
    frase: "Materiais para identificar, embalar e apresentar a sua marca.",
    resumo: "Adesivos, etiquetas, pastas, envelopes e crachás.",
    itens: ["Adesivos", "Etiquetas", "Pastas", "Envelopes", "Crachás"],
  },
  {
    id: "papelaria",
    nome: "Papelaria",
    frase: "Papelaria personalizada com o nome e a identidade da sua empresa.",
    resumo: "Blocos, receituários, talões, cadernos, agendas e calendários.",
    itens: [
      "Blocos",
      "Receituários",
      "Talões",
      "Cadernos",
      "Agendas",
      "Calendários",
    ],
  },
];
