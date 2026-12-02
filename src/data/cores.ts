import type { Grupo } from "./produtos";

export const corDoGrupo: Record<Grupo["id"], { borda: string; tinta: string }> =
  {
    impressao: { borda: "var(--logo-ciano)", tinta: "var(--tinta-ciano)" },
    "materiais-graficos": {
      borda: "var(--logo-magenta)",
      tinta: "var(--tinta-magenta)",
    },
    papelaria: { borda: "var(--logo-amarelo)", tinta: "var(--tinta-amarelo)" },
  };
