# Steel Scrap • Validação visual

O KitLint do RoDesigner avaliou 11 telas em 5 áreas de visualização no Roblox Studio. Foram 55 verificações com **0 erros e 65 avisos**. A contagem inclui avisos repetidos entre telas e formatos.

| Perfil do simulador | Área da câmera em px | Erros | Avisos |
|---|---:|---:|---:|
| Computador, janela do editor | 1452 × 772 | 0 | 5 |
| Computador, Full HD | 1919 × 1079 | 0 | 6 |
| iPad de 10ª geração | 1179 × 819 | 0 | 15 |
| iPhone 17 Pro | 750 × 381 | 0 | 17 |
| Galaxy S22 Ultra | 677 × 338 | 0 | 22 |

As áreas são as medidas pelo cliente em paisagem. O roteiro percorreu HUD, configurações, inventário, montagem, fabricação, seleção de duelo, campanha, PvP, classificação, fila e combate. As cópias de teste usaram dados locais de materiais e uma luta simulada. O cliente registrou a restauração dos controles nativos depois do combate. O arquivo principal não contém esse roteiro.

## Avisos que ficaram

| Regras | Decisão e impacto |
|---|---|
| PH-1, PH-7 | No Galaxy, preservar o tamanho dos alvos deixa o saldo e os comandos proporcionalmente maiores. A dica de coleta ocupa parte do centro até aparecer a ação de cavar. O direcional da luta também usa parte dessa área. |
| PH-12, PH-14 | No celular, os cinco golpes e ações ficam juntos à direita para deixar a mão esquerda livre para o direcional. Os três atalhos do HUD permanecem visíveis. |
| PH-13, TB-4, SPACING | Há margens menores que as sugeridas nos painéis compactos para acomodar textos, prévias e controles. |
| TB-1, TB-2, TB-5 | No iPad, o botão de saída e as ações ficam abaixo do tamanho recomendado para tablet. A margem superior do saldo é de 8 px. A composição preserva a visão do ringue e o espaço para movimentação. |
| MODAL_SCRIM, TAP_THROUGH | A oficina mantém a bancada iluminada para visualizar as cores. Arrastar sobre a ficha informativa também pode girar o robô. |
| BUTTON_LIKE_CARD, ROW_MISALIGNED | A amostra de pintura escura e alguns controles têm cores próximas às dos painéis. Contornos e a marca de seleção ajudam a distingui-los. Jogar é propositalmente mais alto que Carreira e PvP. |
| BACKDROP_INSET, OFFSCREEN | A estampa da fabricação termina na área segura, sobre um fundo que cobre a tela. Em Full HD a área de montagem excede a borda em 1 px, sem corte de controles. |

Nenhuma regra foi desativada. As marcas `KitRole` identificam painéis e ações de luta. Os avisos acima indicam pontos a conferir em aparelhos físicos, especialmente alcance do polegar e nomes compridos.

## Testes funcionais

As 17 suítes locais de `Ferramentas/Validar.ps1` passaram. O gerador também verificou os 39 scripts e o conteúdo da textura após serializar o lugar. Os testes locais não incluem publicação, compras reais nem uma partida entre servidores ao vivo.
