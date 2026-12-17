# WonderTANG Trinity v0.6 — prova física de ocupação (PNR)

**ATENÇÃO: NÃO É FIRMWARE. NÃO GRAVE NENHUM ARQUIVO NA FPGA.**
Este pacote não modifica o cartucho, nem o firmware funcional anterior.
Não é necessário conectar MSX ou JTAG. Execute apenas:
```bash
bash medir.sh
```
Envie RESULTADOS_TRINITY_V06.tar.gz, mesmo se houver erro no Gowin.
O script roda síntese e PnR; se o Gowin gerar uma imagem, o script
descarta as imagens de configuração dentro dos diretórios de prova.
O arquivo de resultados contém somente relatórios/configurações/logs.

## Resultados confirmados v0.5

| Configuração | Logic | Reg | BSRAM |
|---|---:|---:|---:|
| COMBINADO_CACHE4 | 19715 | 10586 | 42 |
| COMBINADO_CACHE2 | 19460 | 10470 | 42 |
| CASCO_REAL_CACHE2 | 19843 | 10752 | 42 |
| CASCO_REAL_GEO512_CACHE2 | 19786 | 10728 | 33 |
| Limite | 20736 | 15915 (com IOB) | 46 |

Todas as sínteses passaram. A ROM compactada economizou os 3 BSRAM
previstos. O casco completo tem 893 unidades Logic e 4 BSRAM livres
na síntese, mas a ocupação de CLS é desconhecida. O firmware V9968+
Geo3D anterior usava 9229/10368 CLS, apesar de usar 13806/20736 Logic.
Logo, não basta passar na síntese: precisamos medir packing e rota.

## O que muda na v0.6
Nenhum algoritmo gráfico novo; mantemos os RTLs da v0.5. Para eliminar
pinos artificiais, a sonda V9990 usa o clk85m existente e entrada
artificial serial a partir de buf_d[0] amostrada. Seus oito bits de
observação são XORizados com o canal vermelho do V9968 antes do DVI.
Isso mantém os dois núcleos observáveis, mas **corromperia a imagem**:
não implementa multiplexador HDMI nem interface V9990/MSX.
O relógio é um compromisso para medir packing; não representa a
arquitetura final da V9990, cujo port original opera em 108 MHz.
Os únicos pinos são os do circuito original da placa.

A cópia do config original preserva os parâmetros da placa; o
desmembramento SDPB32/36->16/18 é desabilitado para contabilizar
corretamente os BSRAM compactados. O Tcl também tenta definir esta
opção explicitamente e registra aviso se a versão do Gowin não aceitar.
Referência: Gowin Software Tcl Commands, opção
-convert_sdp32_36_to_sdp16_18; -opt_goal e -place_option/-route_option.

## Três cenários, executados automaticamente

- PNR_FULL_AREA: Geo1024, cache2, otimização área, pinagem original,
  posicionamento físico interno livre.
- PNR_FULL_FIXO: Geo1024, cache2, otimização auto, mantém também
  as restrições de instâncias/BSRAM e grupos do firmware original.
  Se o Gowin renomear instâncias, este cenário pode falhar por CST,
  mesmo que haja capacidade; o cenário AREA não usa INS_LOC.
- PNR_GEO512_AREA: diagnóstico reduzido, cache2, otimização área,
  posicionamento interno livre. Geo512 NÃO é compatível com todos os
  modelos de Geo1024, pois endereços separados por 512 fazem alias.

Todos mantêm a pinagem I/O e as restrições de clock anteriores.
O Tcl usa run all para a prova completa. O script exclui imagens
de programação que o Gowin possa gerar, sem tocar outras pastas.
Mesmo após PnR concluído, não se pode usar esta sonda como firmware.

## Como interpretar
1. Verificar erros de disponibilidade de CLS/BSRAM, não apenas Logic.
2. Se posicionar, conferir quantidade de CLS no .rpt.txt/.rpt.html.
3. Se rotear, verificar timing, em especial caminho de clk85m.
   Caminhos da sonda artificial não comprovam timing do circuito final.
4. Se o packing for inviável, o próximo passo é uma mudança maior
   de arquitetura; reduções incrementais pequenas não garantem êxito.
5. Se rotear com margem, partir para decodificador 60h-6Fh,
   ponte MSX/WAIT/INT, árbitro SDRAM, relógios, conversão de vídeo
   e seleção por display-enable real, seguido de novo PnR e testes.

## Validação
- A v0.5 foi medida pelo Gowin no computador de Marcelo; os relatórios
  anteriores estão preservados.
- Nenhum Gowin/PnR está disponível neste ambiente. Gerador, arquivos
  de projeto e integridade do ZIP verificados.
- Slang: três tops sem erros, ignorando primitivas Gowin e código DVI
  protegido, que dependem da ferramenta proprietária.
- Esta v0.6 NÃO foi testada no hardware nem garante fechamento de timing.

## Créditos
Geo3D Alex Moncks (MIT); V9968 Takayuki Hara (avisos e restrição de
uso comercial preservados); tiny9990 Shinobu Hashimoto, port de Albert
Herranz (BSD-3), https://github.com/herraa1/msx-vdpcartproto-v9990,
commit 88f686cb2ad21df621909793b797b0b2eb0d1c5d. Casco da WonderTANG
Albert Herranz, baseado no port de Shinobu Hashimoto do HRA! TangCartMSX.
