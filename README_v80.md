# Trinity V80 — GeoPipe

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V80.tar.gz (mesmo em falha).
Requer Verilator (já usado na V75). `--lab-only` omite Gowin; `--full`
roda também a integração geo_shared_memory (compilação longa). NÃO GRAVAR.

## V79 (medida): placement esgotado
place 2 = idêntico ao place 1 (Geo3D 40,454 MHz); place 0: 985 redes não
roteadas; place 3/4: `unknown place option value` nesta versão do Gowin.

## Diagnóstico (budget.tr da V78/V79)
Dois caminhos internos do Geo3D, ambos lógica + rota longa:
1. D_EDGE: eyb → comparadores (eya==eyb, eya<eyb, ylo/yhi vs ycur) →
   decisão (fanout 31/37) → ma (registrador absorvido no DSP mp_35, A[3]).
   −1,328 ns.
2. Heap: smem DO (BSRAM, 2,26 ns) → comparador de chave de 28 bits →
   hmove/hsecond → mux swd / enable hole (fanout 31). Até −1,258 ns.

## Mudança V80 (só rtl/geo3d/geo3d_engine.v)
1. A decisão de D_EDGE é calculada em D_EDGE0 a partir de vy[ek]/vy[ek1],
   os mesmos valores que eya/eyb recebem ali (ycur e ek não mudam entre os
   dois estados), e registrada em e_hz/e_hit/e_in.
2. Toda leitura do heap passa a ser emitida um estado antes (o endereço já
   é conhecido): F_S4 e H_UP2 emitem o pai; D_POP3 e H_DN3 emitem o 1º
   filho; H_DN emite o 2º. As comparações contra srd são registradas em
   H_UP1/H_DN1/H_DN2 (estados que antes só esperavam a BSRAM) e H_UP2/H_DN3
   decidem só com registradores.
Mesmos estados, mesmos ciclos, mesmos comandos para o VDP.

## Prova de equivalência (integration_lab/geo_engine_lockstep_tb.sv)
Motor V78 (integration_lab/geo3d_engine_v78ref.v, só renomeado) e V80 lado
a lado, mesmo estímulo Z80 e mesmo CE do VDP (tempo aleatório). A cada
ciclo comparam-se todas as saídas, o estado, as escritas no heap e
hole/hn/xl/xr. Cenas aleatórias: cubos alinhados (arestas horizontais,
linhas passando por vértices), grades, malhas livres com recorte de tela e
near plane, faces duplicadas (empates de profundidade), até 160 faces;
wireframe, faces e texturas.
- medir.sh: 300 cenas / 900 RUNs / ~90 M ciclos / ~1,06 M comandos: PASS.
- Preparação: 4 seeds × 300 cenas (~358 M ciclos, 4,3 M comandos): PASS.
  Cobertura: 5,7 mil linhas exatamente sobre aresta horizontal, ~13 mil
  subidas e ~43 mil descidas no heap, heap até 88 entradas.
- Mutantes: 5 defeitos plausíveis injetados; os 4 não equivalentes foram
  detectados (o 5º era equivalente de fato). medir.sh repete um mutante e
  exige a detecção ("Aborted" no log é a bancada parando: esperado).
Lint Verilator do top completo: nenhum aviso/erro novo.

## Gowin
Uma rodada, place 1. Aceite por tests/avaliar_timing.py (Fmax das duas
metas; únicos negativos = 4 recoveries gated dos OSER10). RESUMO.txt.
